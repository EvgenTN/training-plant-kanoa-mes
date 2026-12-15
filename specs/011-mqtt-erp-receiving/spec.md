# Feature Specification: MQTT ERP Receiving Integration (Stage 1)

**Feature Branch**: `011-mqtt-erp-receiving`

**Created**: 2026-12-15

**Status**: Draft

**Input**: User description: "Add MQTT to the training plant. Receive receiving orders from ERP via MQTT (RECEIVESCHED Rowsets XML) and send confirmation messages back to ERP via MQTT (RECEIVECONF Rowsets XML). Use Cirrus Link MQTT Engine. Stage 1 sends only the COMP (completion) confirmation, once per order; STRT messages are deferred to a later stage."

## Clarifications

### Session 2026-12-15

All open questions were resolved one-by-one before specification. The decisions are recorded here for traceability:

- **Q1**: Keep `ReceivingOrderItems_Columns` (and the other `_Columns`/`Table` metadata blocks) as-is from the template; parse and emit **row value tag names** exactly as in `ReceivingOrderItems_Row` (`ActualDeliveredSalesQuantity`, `SalesUOM`, `SAPMaterialNum`, `PurchaseOrderMaterialDescription`, `GoodsReceivedQty`, `RcvngOrderNum`, `RcvngOrderItemNum`, `DeliveryOrderItem`, `DeliveryOrderNum`, `DeliveryComplete`). Row names supersede the earlier `TotalQuantity`/`UOM` note.
- **Q2**: STRT messages are **deferred** — not implemented or sent in Stage 1.
- **Q3**: COMP is sent only on successful order close/complete, once per `RcvngOrderNum`, with one item row per received lot (each row's `GoodsReceivedQty` is non-cumulative for that lot). "Receiving part" = lot.
- **Q4**: Inbound mapping — `RcvngOrderNum` → order identifier; `SAPMaterialNum` → item name; `PurchaseOrderMaterialDescription` → item description; `ActualDeliveredSalesQuantity` → required quantity; `SalesUOM` → item unit name; `RequestedDeliveryDateTime` (ISO) → due date; `CRT` → `Scheduled` status; source name `ERP_MQTT`; mode `Production`; asset ignored; no schedule block; only the first inbound item row is processed.
- **Q5**: If more than one inbound item row exists, process the first and log a warning. COMP echoes the inbound `RcvngOrderItemNum`/`DeliveryOrderItem` on every lot row. On COMP rows, `ActualDeliveredSalesQuantity` is empty, material fields are resolved from the item, and `SalesUOM` is the item unit name.
- **Q6**: Persist the inbound line identifiers and the "COMP sent" marker as Kanoa production order metadata (no direct SQL).
- **Q7**: Malformed/unknown data is logged and dropped, with an optional dead-letter message. A failed COMP publish is retried automatically until it succeeds; the "sent" marker is set only after success QoS1 duplicates are handled idempotently (no duplicate orders, no duplicate COMP).
- **Q8**: Add a local broker to the development stack, export/commit the broker client configuration, keep credentials in environment variables, and make all topics configurable.
- **Q9**: Clean up the half-applied client-module wiring in Compose as part of implementation; only the MQTT client module is enabled.

## Context

The Training Plant uses an Ignition/Kanoa MES stack with an existing operator receiving workflow (scheduled orders → receive material into lots → transfer to tanks → confirm receipt and close the order). Today, receiving orders and their completion are communicated to the ERP outside this stack. This feature connects the two systems over MQTT:

- ERP publishes a receiving-order message (RECEIVESCHED) which MES turns into a receiving order that operators can work on.
- When an operator completes/closes that order in MES, MES publishes a confirmation (RECEIVECONF, status `COMP`) back to ERP, listing the material actually received for each lot.

Stage 1 deliberately limits outbound messaging to `COMP`. Start (`STRT`) messages, vendor/vehicle/location metadata, and multi-row inbound orders are future work.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - ERP receiving orders arrive automatically in MES (Priority: P1)

An integration operator or ERP system publishes a RECEIVESCHED XML message for a new receiving order. MES accepts the message and makes the order available to the receiving workflow, identified by `RcvngOrderNum`, with the item, required quantity, unit, due date, and scheduled status from the message. If the same message is delivered again, MES recognizes it and does not create a second order.

**Why this priority**: Without reliable inbound orders there is nothing to receive or confirm. This is the foundation of the whole integration and delivers value on its own.

**Independent Test**: Publish one sample RECEIVESCHED XML message to the orders topic, verify exactly one receiving order appears with the expected values, then publish the same message again and verify no duplicate order appears.

**Acceptance Scenarios**:

1. **Given** a valid RECEIVESCHED message for a new `RcvngOrderNum`, **When** the message is delivered to the orders topic, **Then** exactly one receiving order exists in MES with the item, description, required quantity, unit, due date, and `Scheduled` status taken from the message.
2. **Given** the same message is delivered a second time, **When** MES processes it, **Then** the existing order is recognized and no duplicate order is created.
3. **Given** a message contains more than one item row, **When** MES processes it, **Then** only the first item row is used and a warning is recorded.
4. **Given** a message with a `CRT` status, **When** the order is created, **Then** it is eligible for the receiving workflow as a scheduled order.
5. **Given** the item or unit named in the message does not yet exist in MES, **When** the order is created, **Then** the item and unit are created from the message values and the order references them.
6. **Given** a new order, **When** it is created, **Then** no schedule block is created and no asset is assigned.

---

### User Story 2 - ERP receives an accurate completion confirmation (Priority: P1)

When an operator finishes receiving and closes an order in MES, MES sends a single `COMP` confirmation to ERP. The confirmation lists one row per received lot, each carrying that lot's own received quantity and item details, so ERP can close its side of the order with accurate material information.

**Why this priority**: This is the primary business outcome for ERP — a trustworthy, once-only completion record with the material actually received.

**Independent Test**: Create an order, receive material into one or more lots, close the order through the existing receiving workflow, then inspect the confirmation topic for exactly one `COMP` message with one row per lot.

**Acceptance Scenarios**:

1. **Given** an order with two received lots, **When** the order is successfully closed, **Then** exactly one `COMP` confirmation is published containing two item rows, one per lot.
2. **Given** a `COMP` confirmation, **When** it is inspected, **Then** each row contains the echoed order line identifiers, the item resolved from MES, an empty `ActualDeliveredSalesQuantity`, `SalesUOM` equal to the item's unit name, and `GoodsReceivedQty` equal to that lot's own received quantity (not a running total).
3. **Given** a `COMP` confirmation, **When** it is inspected, **Then** the XML structure matches the provided template: the metadata column blocks are preserved and row values use the template's row tag names.
4. **Given** an order that was already confirmed as complete, **When** the close/complete action is triggered again, **Then** no second `COMP` confirmation is published.
5. **Given** an order completed in MES, **When** ERP receives the confirmation, **Then** it can correlate the message to the order using `RcvngOrderNum`.

---

### User Story 3 - Failures and duplicates cannot corrupt the integration (Priority: P2)

An operations or integration stakeholder needs the MQTT bridge to be safe under bad input and unreliable connectivity. Invalid messages must not create orders; duplicate deliveries must not duplicate effects; and a confirmation that could not be published must be retried automatically until it succeeds, without being sent twice.

**Why this priority**: QoS 1 delivery and real-world broker outages make duplicates and failures routine. Without these safeguards ERP and MES data would drift apart.

**Independent Test**: Send malformed and incomplete messages, replay valid messages, and simulate a broker outage during completion; verify data integrity, dead-letter behavior, and eventual exactly-once confirmation.

**Acceptance Scenarios**:

1. **Given** a malformed XML message or one missing required fields, **When** it is delivered, **Then** no order is created, an error is logged with the topic and the identifier when parseable, and the raw payload is sent to the dead-letter topic when configured.
2. **Given** an item, unit, or status that cannot be resolved or created, **When** the order is processed, **Then** no order is created and the failure is logged with an actionable reason.
3. **Given** the broker is unavailable when an order is closed, **When** the publish fails, **Then** the completion is not marked as confirmed and the system automatically retries until the confirmation is published successfully.
4. **Given** a successful `COMP` publish followed by a gateway restart, **When** the retry process runs, **Then** no duplicate `COMP` is sent.
5. **Given** a duplicate RECEIVESCHED delivery, **When** MES processes it, **Then** messages and logs show the duplicate was recognized and ignored for order creation.

---

### Edge Cases

- Inbound RECEIVESCHED with zero item rows: treated as missing required data, logged, no order created.
- Inbound RECEIVESCHED with multiple item rows: first row processed, warning recorded.
- `RequestedDeliveryDateTime` in an unexpected format: message rejected with an actionable error; no partial order is created.
- Item or unit name that cannot be created: order creation aborts, error logged, optional dead-letter published.
- QoS 1 redelivery of the same order: no duplicate order; no duplicate completion marker.
- Completion published successfully but the confirmation marker could not be recorded: retry logic must not send a second `COMP`.
- Multiple received lots for one order: one confirmation row per lot, each with non-cumulative quantity.
- STRT messages: none sent in this stage; any future start notifications are out of scope.
- Sensitive values: broker credentials must never appear in logs or committed files.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: MES MUST accept RECEIVESCHED XML messages delivered to the configured receiving-orders topic.
- **FR-002**: MES MUST use `RcvngOrderNum` as the stable business identifier and MUST create at most one receiving order per value, regardless of repeated delivery.
- **FR-003**: MES MUST populate the receiving order from the first item row using these mappings: `SAPMaterialNum` → item name, `PurchaseOrderMaterialDescription` → item description, `ActualDeliveredSalesQuantity` → required quantity, `SalesUOM` → item unit name, `RequestedDeliveryDateTime` (ISO format) → due date, and status `CRT` → `Scheduled`.
- **FR-004**: MES MUST create the item and unit from the message values when they do not already exist, and MUST not assign an asset or create a schedule block for the order.
- **FR-005**: MES MUST record the source as `ERP_MQTT` and the mode as `Production` on created orders.
- **FR-006**: MES MUST retain the inbound `RcvngOrderItemNum` and `DeliveryOrderItem` values with the order so they can be echoed in the completion confirmation.
- **FR-007**: When more than one item row is present in an inbound message, MES MUST process only the first row and MUST record a warning.
- **FR-008**: On successful completion/close of an order, MES MUST publish exactly one `COMP` confirmation message to the configured confirmation topic.
- **FR-009**: A `COMP` confirmation MUST contain one item row per received lot, each with the echoed line identifiers, the item resolved from MES, an empty `ActualDeliveredSalesQuantity`, `SalesUOM` equal to the item's unit name, and `GoodsReceivedQty` equal to that lot's own received quantity (non-cumulative).
- **FR-010**: A `COMP` confirmation MUST preserve the template's metadata column blocks and MUST use the row tag names from the provided template.
- **FR-011**: MES MUST NOT send `STRT` confirmation messages in this stage.
- **FR-012**: MES MUST persist a per-order completion marker and MUST set it only after the confirmation is successfully published; the marker MUST survive restarts.
- **FR-013**: MES MUST automatically retry publishing an unconfirmed completion until it succeeds, and MUST NOT publish a second `COMP` for an order already marked as sent.
- **FR-014**: Malformed messages, missing required fields, and unresolvable item/unit/status values MUST be logged with actionable context and MUST NOT create an order.
- **FR-015**: When configured, MES MUST publish rejected messages and their error reason to a dead-letter topic.
- **FR-016**: MES MUST tolerate duplicate message delivery without duplicating orders or completion confirmations.
- **FR-017**: Broker address, credentials, topics, QoS, and TLS settings MUST be configurable per environment, with credentials kept out of version control.
- **FR-018**: A local broker MUST be included in the development stack so the integration can be exercised without external infrastructure.
- **FR-019**: The client connection and namespace configuration MUST be reproducible from version-controlled configuration or documented setup steps.
- **FR-020**: The existing operator receiving workflow MUST remain unchanged; no operator screen behavior is modified by this feature.
- **FR-021**: All new custom logic MUST be confined to the client-specific project area; the shared script project and vendor-provided projects MUST remain untouched.
- **FR-022**: Mutating operations MUST be idempotent and MUST log start and outcome with the affected order and lot identifiers, without logging credentials.

### Key Entities *(include if feature involves data)*

- **ERP Receiving Order (RECEIVESCHED message)**: An XML message from ERP containing a header and item rows, identified by `RcvngOrderNum`; carries item, quantity, unit, due date, and status.
- **Receiving Order (MES production order)**: The MES record created or updated from an ERP message; holds the order identifier, item, quantity, unit, due date, status, source, mode, the inbound line identifiers, and the completion marker.
- **Received Lot**: One MES lot created per physical material receipt, associated with a receiving order; carries its own item, unit, and received quantity.
- **Completion Confirmation (RECEIVECONF, status COMP)**: The XML message sent to ERP after an order is closed; contains one row per received lot with non-cumulative quantities.
- **Dead-letter Message**: A rejected inbound message plus its error reason, routed to a configured topic when processing fails.
- **Integration Configuration**: Broker connection, credentials, QoS, TLS setting, and the orders/confirmations/dead-letter topics.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 100% of valid RECEIVESCHED messages result in exactly one visible receiving order with the expected field values within one minute of delivery.
- **SC-002**: Delivering the same order message three times produces exactly one receiving order and zero duplicates.
- **SC-003**: 100% of completed orders produce exactly one `COMP` confirmation, with one row per received lot and correct non-cumulative quantities.
- **SC-004**: Across ten repeated close/retry attempts and one gateway restart, zero orders receive a second `COMP` confirmation.
- **SC-005**: Every malformed or incomplete message produces zero orders and exactly one logged error plus one dead-letter entry when configured.
- **SC-006**: Operators complete the existing receiving workflow with no change to any operator screen and no additional operator steps.
- **SC-007**: A clean checkout can be brought up from version-controlled configuration alone, with credentials supplied only through the environment.

## Assumptions

- ERP uses the provided Rowsets XML template family; the `ReceivingOrderItems_Columns` and other metadata blocks are preserved as-is, and row values use the tag names shown in `ReceivingOrderItems_Row`.
- `MessageID` is not used for correlation; `RcvngOrderNum` is the single business identifier.
- Only the MQTT client capability of the installed client module is used; no broker, tag-publishing, or message-recording capability from that vendor is used by this feature.
- A local broker is used for development; non-local environments use a broker supplied by the environment with TLS enabled.
- Stage 1 does not send `STRT` messages, does not process inbound vendor/vehicle/location fields, and processes only the first inbound item row.
- No schedule block is created and no asset is assigned for orders created from ERP messages.
- The existing operator receiving workflow and its screens remain unchanged.
- The shared script project and vendor-provided projects are not modified.
- Reasonable industry defaults apply for broker reconnect behavior and message ordering; no strict real-time latency beyond the measurable outcomes is required.
