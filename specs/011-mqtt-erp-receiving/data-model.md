# Data Model: MQTT ERP Receiving Integration (Stage 1)

## Overview

The integration moves three business records across the ERP/MES boundary: an inbound receiving-order message, the MES receiving order created from it, and the outbound completion confirmation. All MES-side state lives in KanoaMES objects accessed through `system.kanoa.*`; no new tables are introduced. Order-scoped integration state (inbound line identifiers and the completion marker) is stored as Kanoa production order metadata.

## Entities

### ERP Receiving Order Message (RECEIVESCHED)

Inbound XML message from ERP. Identified by `RcvngOrderNum`.

| Field (row tag) | Source block | Meaning | Validation | Mapped to MES |
|---|---|---|---|---|
| `RcvngOrderNum` | header + item row | Stable order identifier | Required, non-empty | `workOrderName` (lookup key) |
| `Status` | header row | ERP order status | Only `CRT` accepted | `Scheduled` order status |
| `RcvngOrderType` | header row | Order type | Ignored in Stage 1 | — |
| `SAPMaterialNum` | first item row | Material number | Required, non-empty | `itemName` |
| `PurchaseOrderMaterialDescription` | first item row | Material description | Required | `itemDescription` |
| `ActualDeliveredSalesQuantity` | first item row | Required quantity | Required, numeric > 0 | `reqdQty` |
| `SalesUOM` | first item row | Unit of measure | Required | `itemUnitName` |
| `RequestedDeliveryDateTime` | first item row | Due date/time | Required, ISO format | `dueDate` |
| `RequestedDeliveryDate` | first item row | Legacy date | Ignored (ISO datetime used) | — |
| `RcvngOrderItemNum` | first item row | ERP line number | Stored, echoed in COMP | Order metadata |
| `DeliveryOrderItem` | first item row | ERP delivery line | Stored, echoed in COMP | Order metadata |
| `DeliveryOrderNum` | first item row | ERP delivery number | Stored (informational) | Order metadata (optional) |
| `MessageID` | header + item row | Message identifier | Not used for correlation | — |
| All other header/row fields | — | Vendor, vehicle, location, dates, transport | Ignored in Stage 1 | — |

**Rules**
- Zero item rows: invalid message, no order created.
- More than one item row: first row processed, warning logged.
- Rejected messages are logged and routed to the dead-letter topic when configured.

### Receiving Order (Kanoa Production Order)

MES representation of an ERP receiving order.

| Field | Source | Notes |
|---|---|---|
| `workOrderName` | `RcvngOrderNum` | Stable business key; unique per order |
| `itemId` | resolved/created from `SAPMaterialNum` | Auto-create item when missing |
| `itemDescription` | `PurchaseOrderMaterialDescription` | Updated only on creation in Stage 1 |
| `itemUnitId` | resolved/created from `SalesUOM` | Auto-create unit when missing |
| `reqdQty` | `ActualDeliveredSalesQuantity` | Ordered quantity |
| `dueDate` | `RequestedDeliveryDateTime` | ISO parsed |
| `workOrderStatusId` | resolved from `Scheduled` | `CRT` → `Scheduled` |
| `workOrderSourceId` | resolved/created from `ERP_MQTT` | Source name |
| `modeId` | resolved from `Production` | Mode name |
| `assetId` | — | Ignored (no assignment) |
| Schedule block | — | Not created in Stage 1 |
| Metadata `mqttRcvngOrderItemNum` | `RcvngOrderItemNum` | Echoed in COMP rows |
| Metadata `mqttDeliveryOrderItem` | `DeliveryOrderItem` | Echoed in COMP rows |
| Metadata `mqttDeliveryOrderNum` | `DeliveryOrderNum` | Optional informational |
| Metadata `mqttCompSent` | set on successful publish | Timestamp/message id of COMP; guard against double publish |

**State transitions**

```text
(created from ERP) --[CRT + valid data]--> Scheduled
Scheduled --[operator receives material]--> In Progress (existing workflow)
In Progress --[confirmOrderReceipt success + COMP published]--> Closed / Complete
Closed --[retry scan]--> no further action (mqttCompSent present)
```

The `mqttCompSent` marker is written only after a successful publish. Orders closed without a marker are candidates for the retry scan.

### Received Lot

One MES lot per physical material receipt, created by the existing receiving workflow.

| Field | Notes |
|---|---|
| `lotName` / `lotId` | Source for confirmation row identity |
| `workOrderId` | Links lot to the receiving order |
| `itemId` / `itemName` | Resolved from the order item |
| `itemUnitName` | Kanoa unit name, emitted as `SalesUOM` in COMP |
| Received quantity | That lot's own non-cumulative received quantity, emitted as `GoodsReceivedQty` |

**Rule**: quantities are never summed for confirmation output; one row per lot, each independent.

### Completion Confirmation (RECEIVECONF, status COMP)

Outbound XML message to ERP, sent once per order.

| Field | Rule |
|---|---|
| `MessageType` | `RECEIVECONF` |
| `Status` | `COMP` |
| `RcvngOrderNum` | Copied from the order identifier |
| `RcvngOrderItemNum`, `DeliveryOrderItem` | Echoed from order metadata (same on every lot row) |
| `SAPMaterialNum`, `PurchaseOrderMaterialDescription` | Resolved from the Kanoa item on the lot/order |
| `ActualDeliveredSalesQuantity` | Empty (per decision) |
| `SalesUOM` | Kanoa item unit name |
| `GoodsReceivedQty` | Received quantity of that specific lot |
| `DeliveryComplete` | Set as appropriate for completion |
| Item rows | One `ReceivingOrderItems_Row` per received lot |

### Dead-letter Message

| Field | Notes |
|---|---|
| Raw payload | Original inbound message |
| Error reason | Actionable, no secrets |
| Topic/identifier | Topic and `RcvngOrderNum` when parseable |

### Integration Configuration

| Setting | Scope | Notes |
|---|---|---|
| Broker host/port | Environment | Local dev uses internal broker |
| Username/password | Environment only | Never committed or logged |
| TLS enabled | Environment | Off local, on non-local |
| QoS | Environment | 1 |
| Orders / confirmations / dead-letter topics | Environment/config | Configurable per environment |
| Cirrus connection + namespace | Exported Gateway config | Reproducible from version control |

## Relationships

```text
ERP RECEIVESCHED message (1) --creates/updates--> Receiving Order (1)
Receiving Order (1) --has many--> Received Lots (0..n)
Receiving Order (1) --produces at most one--> COMP Confirmation (1)
COMP Confirmation (1) --contains many--> Confirmation item rows (= received lots)
Rejected message (1) --optional--> Dead-letter Message (1)
```

## Validation Rules Summary

- `RcvngOrderNum` required; lookup before any insert; duplicate delivery must not duplicate the order.
- Required inbound fields must be valid before any write; no partial order creation on failure.
- Only status `CRT` is accepted and maps to `Scheduled`.
- Only the first inbound item row is processed.
- `COMP` marker set only after successful publish; retry scan targets closed orders lacking the marker.
- Every mutation logs start and outcome with order and lot identifiers, without credentials.
