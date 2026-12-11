# Contracts: Show Previously Received Lots for the Order

## C1. `kanoaCustomCore/components/lotOperationEditor` (LOE): new input param

| Param | Type | Default | Meaning |
|-------|------|---------|---------|
| `workOrderId` | int or null | `null` | When set, Output Lots lists every Receive output lot event of this order, and earlier lots can be edited and deleted in place. When `null`, the behavior is identical to the current copy. |

The existing params (`value`, `lotOperationName`, `serialName`, `orderNumber`) are unchanged.

## C2. LOE behavior when `workOrderId` is set

| Element | Contract |
|---------|----------|
| `custom.outputLotEvents.data` | Built as in [data-model.md](../data-model.md): the order's rows ∪ the current-event rows, de-duplicated by `lotEventId` and sorted by `tStamp` descending. Re-evaluated when `params.value` or `params.workOrderId` changes, and on `refreshBinding`. |
| `btnEditLotEvent` | Opens `components/outputLotEventEditor` with the selected row's own `lotOperationEventId`. |
| `btnDeleteLotEvent` | Unchanged: `deleteLotEvent(lotEventId)`, then a refresh. |
| `sendOutputLotEvent` handler | New row, or a row in the current event: today's path (append or replace, then `saveLotOperation`). A row in an earlier event: `system.kanoa.lot.updateLotEvent(...)`, then a refresh, then a reply `outputLotEventSaved {'ok', 'message'}` (scope `page`). Failures show a toast and reply `ok: False`. |
| `saveLotOperation` | Sends `executeLotOperation` only the current-event rows plus new rows. The other rows in the table are never sent. |

## C3. `training/receiveMaterial`

The embedded LOE gets a property binding `props.params.workOrderId` ← `view.custom.order.workOrderId`. No other change.

## C4. `components/outputLotEventEditor` (OLE)

No interface change is expected. It already loads an existing lot event by `lotEventId` and replies through `outputLotEventSaved`. If the implementation finds that the payload lacks a key `updateLotEvent` requires, the LOE handler fills it from the table row. The OLE is not changed.
