# Contract: Outbound RECEIVECONF / COMP (MES → ERP)

## Transport

| Property | Value |
|---|---|
| Topic | Configurable; default `training-plant/erp/receiving/confirmations` |
| Direction | MES publishes (Cirrus Link MQTT Engine), ERP subscribes |
| QoS | 1 |
| Payload | UTF-8 XML text, SAP-style `Rowsets` document |
| Frequency | Exactly once per `RcvngOrderNum` |
| Trigger | Successful `confirmOrderReceipt` in `custom.ops.receiving` |

## Envelope rules

- `MessageType` in the header = `RECEIVECONF`.
- Header row `Status` = `COMP` (the only status emitted in Stage 1; `STRT` is deferred).
- Preserve `ReceivingOrderHeader_Columns`, `ReceivingOrderItems_Columns`, `ReceivingOrderText_Columns` and `Table` metadata blocks as-is from the provided template.
- Emit row value tags using the names shown in `ReceivingOrderItems_Row` (see below), not the legacy column metadata names.

```xml
<Rowsets>
  <Rowset>
    <Columns><!-- preserved template header columns --></Columns>
    <Rows>
      <Row>
        <!-- MessageType = RECEIVECONF; Status = COMP; RcvngOrderNum = <order number> -->
      </Row>
    </Rows>
  </Rowset>
  <Rowset>
    <Columns><!-- ReceivingOrderItems_Columns preserved verbatim --></Columns>
    <Rows>
      <!-- one Row per received lot -->
      <Row>
        <RcvngOrderNum>...</RcvngOrderNum>
        <RcvngOrderItemNum>...</RcvngOrderItemNum>
        <DeliveryOrderItem>...</DeliveryOrderItem>
        <SAPMaterialNum>...</SAPMaterialNum>
        <PurchaseOrderMaterialDescription>...</PurchaseOrderMaterialDescription>
        <ActualDeliveredSalesQuantity></ActualDeliveredSalesQuantity>
        <SalesUOM>...</SalesUOM>
        <GoodsReceivedQty>...</GoodsReceivedQty>
        <DeliveryComplete>...</DeliveryComplete>
      </Row>
    </Rows>
  </Rowset>
</Rowsets>
```

## Item row rules (one row per received lot)

| Tag | Rule |
|---|---|
| `RcvngOrderNum` | Order business key; ERP correlates on this field. |
| `RcvngOrderItemNum` | Echoed from inbound order metadata (same value on every lot row). |
| `DeliveryOrderItem` | Echoed from inbound order metadata (same value on every lot row). |
| `DeliveryOrderNum` | Echoed from inbound metadata when available. |
| `SAPMaterialNum` | Resolved from the Kanoa item on the lot/order. |
| `PurchaseOrderMaterialDescription` | Resolved from the Kanoa item description. |
| `ActualDeliveredSalesQuantity` | **Empty** (confirmed decision). |
| `SalesUOM` | Kanoa item unit name. |
| `GoodsReceivedQty` | That lot's own received quantity; **non-cumulative**, independent per row. |
| `DeliveryComplete` | Set as appropriate for completion. |
| `MessageID` | Not used for correlation; may be generated for diagnostics. |

## Once-only guarantee and retry

- Persistence: `mqttCompSent` marker on the production order, written only after the publish succeeds.
- Before publishing, check the marker; if present, skip (no second `COMP`).
- If publish fails: log error, leave marker unset; a Gateway timer scans closed orders without the marker and retries.
- After a successful publish followed by a gateway restart, the retry scan MUST NOT send a second `COMP`.
- If the publish succeeds but the marker write fails, retry logic MUST NOT send a second `COMP` (dedupe before publish with a pending/sent state recorded atomically where possible; otherwise treat publish-then-marker as a single logical operation and reconcile on retry using ERP-visible order state — final mechanism recorded in `research.md`).
