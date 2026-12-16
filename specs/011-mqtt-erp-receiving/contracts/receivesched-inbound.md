# Contract: Inbound RECEIVESCHED (ERP → MES)

## Transport

| Property | Value |
|---|---|
| Topic | Configurable; default `training-plant/erp/receiving/orders` |
| Direction | ERP publishes, MES subscribes (Cirrus Link MQTT Engine) |
| QoS | 1 (duplicates possible; handlers MUST be idempotent) |
| Payload | UTF-8 XML text, SAP-style `Rowsets` document |
| Auth | Required; credentials from environment only |

## XML envelope

The document follows the provided RECEIVESCHED template family:

```xml
<Rowsets>
  <Rowset>
    <Columns>
      <!-- Preserved template metadata; not used for parsing values -->
    </Columns>
    <Rows>
      <Row>
        <!-- ReceivingOrderHeader_Row values -->
      </Row>
    </Rows>
  </Rowset>
  <Rowset>
    <Columns>
      <!-- ReceivingOrderItems_Columns: preserve verbatim from the template -->
    </Columns>
    <Rows>
      <Row>
        <!-- ReceivingOrderItems_Row values (tag names below) -->
      </Row>
    </Rows>
  </Rowset>
</Rowsets>
```

The `ReceivingOrderHeader_Columns`, `ReceivingOrderItems_Columns`, and `ReceivingOrderText_Columns` blocks (and their `Table` metadata) are preserved as-is from the provided template. Row values are read by **row tag name**, not by column metadata name.

## Header row (`ReceivingOrderHeader_Row`)

| Tag | Required | Rule |
|---|---|---|
| `RcvngOrderNum` | Yes | Business correlation key; maps to MES `workOrderName`. `MessageID` is NOT used for correlation. |
| `Status` | Yes | Only `CRT` accepted; maps to MES status `Scheduled`. |
| `RcvngOrderType` | No | Ignored in Stage 1. |
| `MessageID` | No | Ignored for correlation; may be logged for diagnostics. |

## Item row (`ReceivingOrderItems_Row`)

Only the **first** item row is processed. If more rows exist, process the first and log a warning. Zero rows is a validation failure.

| Tag | Required | MES mapping / rule |
|---|---|---|
| `RcvngOrderNum` | Yes | Must match/identify the order; stable key. |
| `SAPMaterialNum` | Yes | `itemName`; auto-create item when missing. |
| `PurchaseOrderMaterialDescription` | Yes | `itemDescription`. |
| `ActualDeliveredSalesQuantity` | Yes | `reqdQty`; numeric > 0. |
| `SalesUOM` | Yes | `itemUnitName`; look up/create as-is. |
| `RequestedDeliveryDateTime` | Yes | `dueDate`; ISO format. |
| `RcvngOrderItemNum` | Yes | Persist as order metadata; echo in COMP. |
| `DeliveryOrderItem` | Yes | Persist as order metadata; echo in COMP. |
| `DeliveryOrderNum` | No | Persist as informational metadata. |
| `RequestedDeliveryDate` | No | Ignored; ISO datetime is authoritative. |
| `DeliveryComplete`, `Plant`, `SAPStorageLocation`, `ReceivingPoint`, `VehicleID`, vendor fields | No | Ignored in Stage 1. |
| `GoodsReceivedQty` | No | Not consumed on inbound Stage 1. |

> Note: legacy template column metadata declares `TotalQuantity`, `UOM`, `SAPMaterialNumber`, `SAPMaterialDescription`, but the **row value tags** above are authoritative (session decision Q1/Q1a).

## Processing contract

1. Parse XML and locate header row and item rows.
2. Validate all required fields before any MES write; no partial order creation.
3. Look up an existing order by `workOrderName = RcvngOrderNum`; update if present, create if absent (no schedule block, no asset).
4. Persist `RcvngOrderItemNum` / `DeliveryOrderItem` as production order metadata for later COMP echo.
5. Log start and outcome with `RcvngOrderNum`; never log credentials.
6. On duplicate delivery: no second order; no `STRT` message (deferred).
7. On failure: log named-logger error with topic and identifier when parseable; drop; publish raw payload + error to the dead-letter topic when configured.
