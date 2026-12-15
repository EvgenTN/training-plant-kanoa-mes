---

description: "Task list for MQTT ERP Receiving Integration (Stage 1)"
---

# Tasks: MQTT ERP Receiving Integration (Stage 1)

**Input**: Design documents from `/specs/011-mqtt-erp-receiving/`

**Prerequisites**: [plan.md](plan.md) (required), [spec.md](spec.md) (required for user stories), [research.md](research.md), [data-model.md](data-model.md), [contracts/](contracts/), [quickstart.md](quickstart.md)

**Organization**: Tasks are grouped by user story. Only `COMP` is implemented; `STRT` is explicitly out of scope. No automated test suite is requested — verification tasks use Jython 2.7.4 compilation, repo diff guards, and the `quickstart.md` end-to-end checks.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Different file, no dependency on incomplete tasks
- **[Story]**: US1, US2, US3; omitted in Setup, Foundational, and Polish phases
- Exact file paths are included in every task

## Path Conventions

- Repository root: `/home/yehor/Projects/kanoa/training-plant-kanoa-mes`
- Script modules: `services/ignition/projects/kanoaCustomCore/ignition/script-python/...`
- Cirrus config: `services/ignition/config/resources/core/com.cirruslink.mqtt.engine.gateway/...`
- Gateway hooks: `services/ignition/projects/kanoaCustomCore/ignition/tag-change/...` and `.../ignition/timer/...` (Ignition 8.3 Gateway Event Scripts as plain `.py` resources; gateway tag scripts cannot access project modules — deviation recorded in plan.md Principle VI approval)

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Broker, environment, module, Cirrus config, script module skeleton, and Gateway hooks.

- [X] T001 Add a pinned Mosquitto service to `docker-compose.yaml` for local development: internal-only MQTT on `1883`, auth enabled, credentials from `${MQTT_USERNAME}` / `${MQTT_PASSWORD}`, and make the `kanoa` service depend on it. Normalize the existing Cirrus wiring in `docker-compose.yaml` so only MQTT Engine is enabled in `GATEWAY_MODULES_ENABLED`, `ACCEPT_MODULE_LICENSES`, and `ACCEPT_MODULE_CERTS` (`com.cirruslink.mqtt.engine.gateway`), with the mount `./services/third-party-modules/MQTT-Engine-signed.modl` retained.
- [X] T002 [P] Extend `.env.example` with documented placeholders only (no real values): `MQTT_BROKER_HOST`, `MQTT_BROKER_PORT=1883`, `MQTT_USERNAME`, `MQTT_PASSWORD`, `MQTT_TLS_ENABLED=false`, `MQTT_QOS=1`, `MQTT_TOPIC_ORDERS=training-plant/erp/receiving/orders`, `MQTT_TOPIC_CONFIRMATIONS=training-plant/erp/receiving/confirmations`, `MQTT_TOPIC_DLQ=training-plant/erp/receiving/dlq`, and `MQTT_SERVER_NAME=Chariot SCADA`.
- [X] T003 [P] Create the new script module skeleton `services/ignition/projects/kanoaCustomCore/ignition/script-python/custom/erp/mqtt/code.py` and leaf `resource.json` with `scope: "A"`, `version: 1`, `restricted: false`, `overridable: true`, `files: ["code.py"]`, `attributes.hintScope: 2` (copy the exact pattern from `services/ignition/projects/kanoaCustomCore/ignition/script-python/custom/ops/receiving/resource.json`; do not add a `resource.json` to parent package folders).
- [X] T004 [P] Add Cirrus custom-namespace config to `services/ignition/config/resources/core/com.cirruslink.mqtt.engine.gateway/custom-namespace/ERP Receiving Orders/config.json` + `resource.json`: subscription `training-plant/erp/receiving/orders`, `qoS1: true`, `jsonPayload: false` (raw XML string tag), `charset: UTF-8`, `rootFolder: ERP/Receiving`, `tagName: Orders`, `writableTags: false`. Add the mapping `services/ignition/config/resources/core/com.cirruslink.mqtt.engine.gateway/namespace-server-set/ERP Receiving Orders-Default Set/config.json` + `resource.json` to `Default Set`. Update `services/ignition/config/resources/core/com.cirruslink.mqtt.engine.gateway/server/Chariot SCADA/config.json` URL from `tcp://localhost:1883` to the Compose broker service name (`tcp://mosquitto:1883`); do not commit plaintext credentials. Record the resulting raw-payload tag path (e.g. `[MQTT Engine]ERP/Receiving/Orders`) for T009.
- [X] T005 Configure thin Gateway hooks as Ignition 8.3 Gateway Event Scripts (plain `.py` resources in `kanoaCustomCore`; gateway tag scripts cannot access project modules — verified at runtime): a tag-change script on `[MQTT Engine]ERP/Receiving/training-plant/erp/receiving/orders/Orders` calling `custom.erp.mqtt.handleInboundOrder` (`ignition/tag-change/ERP Receiving Orders/onTagChange.py`), a 60s timer calling `custom.erp.mqtt.retryPendingConfirmations` (`ignition/timer/ERP MQTT Confirmations Retry/handleTimerEvent.py`), and env-driven broker/namespace configuration (orders + loopback confirmations namespaces) applied by `custom.erp.mqtt.applyBrokerConfiguration()` via `system.cirruslink.engine.updateConfig` on the first timer run. No business logic in hook scripts; keep `KANOA_SCRIPTS/ignition/event-scripts/` and `kanoaAPP` untouched.

**Checkpoint**: Broker, env, Cirrus config, module skeleton, and Gateway hooks exist in version control; no user story work starts before this is complete.

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Shared helpers in the new module — config, XML, logging, DLQ — required by every user story.

**⚠️ CRITICAL**: No user story work can begin until this phase is complete.

- [X] T006 Implement `getLogger()`, `getConfig()`, and `makeResult(status, message, data=None)` in `services/ignition/projects/kanoaCustomCore/ignition/script-python/custom/erp/mqtt/code.py`: named logger `custom.erp.mqtt`; config from environment/defaults for broker server name, topics, QoS, TLS, and DLQ enablement; no credential values logged; Jython 2.7 syntax, tabs, lowerCamelCase, Args/Returns/Updated docstrings.
- [X] T007 Implement XML helpers in `services/ignition/projects/kanoaCustomCore/ignition/script-python/custom/erp/mqtt/code.py` using `xml.dom.minidom`: `parseReceivesched(xmlText)` returning header row and item rows by row tag name, and `buildReceiveconf(headerValues, itemRows)` that embeds the preserved `ReceivingOrderHeader_Columns`, `ReceivingOrderItems_Columns`, `ReceivingOrderText_Columns`, and `Table` metadata blocks verbatim from the provided template. Reject empty item lists and malformed XML with explicit exceptions.
- [X] T008 Implement `publishToTopic(serverName, topic, payloadText, qos=1, retained=False)` and `publishToDlq(rawPayload, errorReason)` in `services/ignition/projects/kanoaCustomCore/ignition/script-python/custom/erp/mqtt/code.py`: encode XML to UTF-8 bytes for `system.cirruslink.engine.publish(serverName, topic, payloadByteArray, qos, retained)`; DLQ publishes only when configured; error logs include topic and parseable `RcvngOrderNum` and never credentials.

**Checkpoint**: Foundation ready — user stories can proceed.

---

## Phase 3: User Story 1 - ERP receiving orders arrive automatically in MES (Priority: P1) 🎯 MVP

**Goal**: A RECEIVESCHED XML message on the orders topic becomes exactly one Scheduled MES receiving order with item, quantity, unit, due date, and inbound line identifiers; duplicate delivery creates no second order.

**Independent Test**: Publish the sample RECEIVESCHED XML to `training-plant/erp/receiving/orders`, verify one order with expected values and metadata and no schedule block, then republish and verify no duplicate. (See [quickstart.md](quickstart.md) scenario 1.)

### Implementation for User Story 1

- [X] T009 [US1] Implement `validateReceivesched(header, itemRows)` in `services/ignition/projects/kanoaCustomCore/ignition/script-python/custom/erp/mqtt/code.py`: require `RcvngOrderNum`, `SAPMaterialNum`, `PurchaseOrderMaterialDescription`, `ActualDeliveredSalesQuantity` (numeric > 0), `SalesUOM`, `RequestedDeliveryDateTime` (ISO), `RcvngOrderItemNum`, `DeliveryOrderItem`; accept only header `Status=CRT`; reject zero rows; if more than one row, process only the first and log a warning via the named logger.
- [X] T010 [US1] Implement `resolveOrderLookups(validated)` in `services/ignition/projects/kanoaCustomCore/ignition/script-python/custom/erp/mqtt/code.py`: use `system.kanoa.item.getItems` / `addItem` and `getItemUnits` / `addItemUnit` to look up or create item/unit exactly as in `services/ignition/projects/KANOA_SCRIPTS/ignition/script-python/kanoaScripts/custom/ops/erp/code.py:130-160`; resolve source name `ERP_MQTT`, mode `Production`, status `Scheduled` via `system.kanoa.order.getProductionOrderSource` / `getModes` / `getProductionOrderStates`; fail explicitly if any cannot be resolved/created.
- [X] T011 [US1] Implement `upsertReceivingOrder(validated)` in `services/ignition/projects/kanoaCustomCore/ignition/script-python/custom/erp/mqtt/code.py`: look up by `workOrderName = RcvngOrderNum`; call `addProductionOrder` or `updateProductionOrder` via `system.kanoa.*` with `reqdQty = ActualDeliveredSalesQuantity`, `dueDate` from ISO `RequestedDeliveryDateTime`, `itemUnitName = SalesUOM`, source `ERP_MQTT`, mode `Production`; ignore `assetId` and create no schedule block (depends on T009, T010).
- [X] T012 [US1] Implement `storeInboundLineMetadata(workOrderId, validated)` in `services/ignition/projects/kanoaCustomCore/ignition/script-python/custom/erp/mqtt/code.py`: persist `mqttRcvngOrderItemNum`, `mqttDeliveryOrderItem`, and `mqttDeliveryOrderNum` using `getProductionOrderMetaData` / `addProductionOrderMetaData` / `updateProductionOrderMetaData` as in `services/ignition/projects/KANOA_SCRIPTS/ignition/script-python/kanoaScripts/custom/ops/erpExamples/code.py:203-214`; do not store vendor/vehicle/location fields this stage (depends on T011).
- [X] T013 [US1] Implement `handleInboundOrder(payload, topic=None)` in `services/ignition/projects/kanoaCustomCore/ignition/script-python/custom/erp/mqtt/code.py`: parse → validate → upsert → store metadata; log start and outcome with `RcvngOrderNum` using the named logger; on any failure call `publishToDlq` and return an explicit error result; never create a partial order; no `STRT` publish anywhere (depends on T006-T012).
- [X] T014 [US1] Verify US1 manually per [quickstart.md](quickstart.md) scenario 1 and scenario 2: valid message creates one Scheduled order with correct fields and metadata, duplicate creates none, multi-row logs a warning and uses the first row, malformed/invalid messages create no order and emit a DLQ entry when configured.

**Checkpoint**: US1 is independently functional — inbound orders are live and idempotent; MVP can be demonstrated.

---

## Phase 4: User Story 2 - ERP receives an accurate completion confirmation (Priority: P1)

**Goal**: Closing an order in the existing receiving workflow publishes exactly one `COMP` RECEIVECONF message with one row per received lot and non-cumulative quantities.

**Independent Test**: Receive material into two lots, close via `confirmOrderReceipt`, and inspect the confirmation topic for one `COMP` message with two correct item rows and no `STRT`. (See [quickstart.md](quickstart.md) scenario 3.)

### Implementation for User Story 2

- [X] T015 [US2] Implement `collectReceivedLots(workOrderId)` in `services/ignition/projects/kanoaCustomCore/ignition/script-python/custom/erp/mqtt/code.py`: enumerate distinct Receive output events per lot with `system.kanoa.lot.getLotEvents({'workOrderId': workOrderId, 'lotOperationName': 'Receive', 'itemSourceName': 'output'})` and per-lot quantities with `system.kanoa.lot.getLotActivity({'lotId': lotId, 'hasQty': True})`, following `services/ignition/projects/kanoaCustomCore/ignition/script-python/custom/ops/receiving/code.py:1069-1093`; never use cumulative `getReceivedQtyForOrder()`; resolve each lot's `SAPMaterialNum`, `PurchaseOrderMaterialDescription`, and `SalesUOM` from Kanoa item/unit.
- [X] T016 [US2] Implement `buildCompPayload(order, lots, metadata)` in `services/ignition/projects/kanoaCustomCore/ignition/script-python/custom/erp/mqtt/code.py`: header `MessageType=RECEIVECONF`, `Status=COMP`, `RcvngOrderNum`; one `ReceivingOrderItems_Row` per lot with echoed `RcvngOrderItemNum`/`DeliveryOrderItem` (and `DeliveryOrderNum`) from order metadata, `ActualDeliveredSalesQuantity` empty, `GoodsReceivedQty` = that lot's own quantity, `SalesUOM` = Kanoa item unit name, and `DeliveryComplete` set as appropriate; preserve metadata blocks verbatim via T007 (depends on T007, T015).
- [X] T017 [US2] Implement `publishCompletionOnce(workOrderId)` in `services/ignition/projects/kanoaCustomCore/ignition/script-python/custom/erp/mqtt/code.py`: check `mqttCompSent` first and skip if present; write `mqttCompPending` with a stable message id before publish; call `publishToTopic(...)` on the confirmations topic at QoS 1; set `mqttCompSent` only after success; keep pending+sent state safe against publish-succeeded-but-marker-failed per research.md §6; return an explicit result and log start/outcome with workOrderId, order number, and lot ids (depends on T012, T016, T008).
- [X] T018 [US2] Add one call to `custom.erp.mqtt.publishCompletionOnce(workOrderId)` in `services/ignition/projects/kanoaCustomCore/ignition/script-python/custom/ops/receiving/code.py` immediately after `data['closed'] = True` at line 1138, before the success log: wrap in try/except that logs through `system.util.getLogger('custom.ops.receiving')` and does not alter the `makeResult('SUCCESS', ...)` outcome or operator-visible message; do not move any receiving logic (depends on T017).
- [X] T019 [US2] Verify US2 manually per [quickstart.md](quickstart.md) scenario 3 and 4: one `COMP` with one row per lot, correct field values and preserved XML blocks, no `STRT`, and a repeated close produces no second `COMP`.

**Checkpoint**: US2 works independently; US1 + US2 deliver the full happy-path integration.

---

## Phase 5: User Story 3 - Failures and duplicates cannot corrupt the integration (Priority: P2)

**Goal**: Invalid messages are logged and dead-lettered without creating orders; duplicate deliveries are harmless; a failed `COMP` publish retries automatically until success and is never duplicated.

**Independent Test**: Send malformed and replayed messages, simulate a broker outage at close time, restart the Gateway, and verify no duplicate orders/confirmations and eventual delivery. (See [quickstart.md](quickstart.md) scenarios 2, 4, 5.)

### Implementation for User Story 3

- [X] T020 [US3] Implement `retryPendingConfirmations()` in `services/ignition/projects/kanoaCustomCore/ignition/script-python/custom/erp/mqtt/code.py`: scan Kanoa orders via `system.kanoa.order.getProductionOrders` for orders with source `ERP_MQTT` and status `Closed` that lack `mqttCompSent`, call `publishCompletionOnce(workOrderId)` for each, and log counts/outcome with the named logger; ensure a pending+sent order is never republished (depends on T017).
- [X] T021 [US3] Wire the T005 Gateway timer hook to `custom.erp.mqtt.retryPendingConfirmations()` via the Gateway Event Script timer resource `services/ignition/projects/kanoaCustomCore/ignition/timer/ERP MQTT Confirmations Retry/handleTimerEvent.py` (60 seconds fixed delay; deviation recorded in plan.md) and ensure the hook contains no business logic (depends on T020).
- [X] T022 [US3] Verify US3 per [quickstart.md](quickstart.md) scenarios 2, 4, and 5: malformed/invalid messages produce zero orders and one DLQ entry when configured; duplicate RECEIVESCHED produces no duplicate order; broker outage delays but does not lose `COMP`; after restart and retry there is exactly one `COMP` and the `mqttCompSent` marker is set; no secrets appear in logs.

**Checkpoint**: All user stories are independently functional and failure-safe.

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Documentation, runtime-correct verification, governance guards, and final end-to-end validation.

- [X] T023 [P] Update `README.md` with local broker startup, `.env` setup, MQTT topics/QoS/TLS/auth, Cirrus custom namespace and connection setup/export, Gateway hook export steps, and pointers to `quickstart.md` and the contracts; explicitly state that Stage 1 sends no `STRT` messages.
- [X] T024 Compile every new/changed script file with **Jython 2.7.4** (`services/ignition/projects/kanoaCustomCore/ignition/script-python/custom/erp/mqtt/code.py` and `services/ignition/projects/kanoaCustomCore/ignition/script-python/custom/ops/receiving/code.py`) and fix all errors; do not use `python3 -m py_compile` as the gate (per research.md §9).
- [X] T025 Run repo guards: `git diff --stat` must show no changes under `services/ignition/projects/KANOA_SCRIPTS/` or `services/ignition/projects/kanoaAPP/`; grep for `STRT` publishing must find none; grep for plaintext `MQTT_PASSWORD` values in tracked files must find none; confirm `.env` is gitignored.
- [X] T026 Run the full [quickstart.md](quickstart.md) validation against the running stack (all five scenarios) and record the observed evidence; fix any failing scenario before handoff.
- [X] T027 Review `plan.md` Principle VI approval record against the final implementation and update the "Proposed names and locations" section if the actual hooks/modules differ; no new UI components or custom tables are permitted.

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies — can start immediately. T004/T005 must agree on the raw-payload tag path.
- **Foundational (Phase 2)**: Depends on T003 (module skeleton) and T004/T005 (config/hooks) — BLOCKS all user stories.
- **User Stories (Phase 3+)**: All depend on Phase 2. US1 and US2 are independent after the foundation; US3 depends on US2's publish path.
- **Polish (Phase 6)**: Depends on all desired user stories.

### User Story Dependencies

- **US1 (P1)**: After Phase 2 — no dependencies on other stories. MVP.
- **US2 (P1)**: After Phase 2 — uses the metadata keys written by US1 (T012) and the XML helpers from Phase 2; independently testable with a manually created order.
- **US3 (P2)**: After US2 — retry calls US2's `publishCompletionOnce`; DLQ validation uses US1's handler.

### Within Each User Story

- Helpers before orchestration; parsing/validation before Kanoa writes; publish before hook; verification last.
- No test-first tasks: the feature did not request TDD/automated tests; verification tasks use compile + end-to-end checks.

### Parallel Opportunities

- T001–T004 can run in parallel (different files).
- T006→T008 share `code.py` and are sequential; only T002/T003/T004 are parallel in Setup.
- All US1/US2/US3 implementation tasks share `code.py`; sequence them within one writer.
- T023 and T024–T025 can run in parallel after implementation.

## Parallel Example: User Story 1

```text
Task: "Implement validateReceivesched(...) in .../custom/erp/mqtt/code.py"       (T009)
Task: "Implement resolveOrderLookups(...) in .../custom/erp/mqtt/code.py"       (T010)
# Then, in order: T011 upsert -> T012 metadata -> T013 handler -> T014 verify
```

---

## Implementation Strategy

### MVP First (User Story 1 only)

1. Complete Phase 1 (broker, env, Cirrus config, module skeleton, hooks).
2. Complete Phase 2 (config, XML, logger, DLQ helpers).
3. Complete Phase 3 (US1) and validate with quickstart scenario 1.
4. STOP — inbound ERP orders are live and idempotent. Deploy/demo if ready.

### Incremental Delivery

1. Setup + Foundational → foundation ready.
2. US1 → validate inbound ordering → MVP.
3. US2 → validate `COMP` confirmation → full happy path.
4. US3 → validate failure/retry behavior → production-safe integration.
5. Polish → docs, Jython compile, governance guards, full quickstart.

### Single-Developer Strategy

Execute T001→T027 sequentially, grouping same-file edits (`code.py`) into single passes. Commit after each phase checkpoint.

---

## Notes

- [P] means different files or no dependency on incomplete tasks; same-file edits are grouped to avoid conflicts.
- [Story] labels map tasks to spec.md user stories for traceability.
- All new business logic stays in `kanoaCustomCore`; `KANOA_SCRIPTS` and `kanoaAPP` are untouched.
- No `STRT` implementation in any task; no schedule block; no asset assignment; no direct SQL.
- Commit after each task or logical group; stop at each checkpoint to validate independently.
