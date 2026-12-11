# Data Model: 008

No schema changes. All data goes through native Kanoa APIs.

| Entity | Source (Kanoa) | Used fields | Change by this feature |
|---|---|---|---|
| Order | `getProductionOrders({'workOrderId'})` | workOrderId, workOrderName, workOrderStatusName | Status → **Closed** (`updateProductionOrderField … 'workOrderStatusId'`) |
| Order status | `getProductionOrderStates({'workOrderStatusName': 'Closed'})` | workOrderStatusId | none |
| Order's lots | `getLotEvents({'workOrderId', 'lotOperationName': 'Receive', 'itemSourceName': 'output'})` | lotId, lotName | none (read) |
| Lot location | `getLotActivity({'lotId', 'hasQty': True})` | assetId, assetPath, lotEventQty, lotStateId, itemId, itemUnitId, workOrderId | Moved to tank by a Transfer |
| Transfer | `executeLotOperation(Transfer, [input @source], [output @tank])` | new lotOperationEvent + 2 lot events per lot/location | **new rows** |
| Destination tank | `getAssets({'assetId', 'enabled': True})` | Storage Location under `Training Plant\Bulk Storage\` | none |

## View state (Receive Material)

| Property | Type | Meaning |
|---|---|---|
| `custom.orderLotCount` (new) | int | Number of Receive output lot events linked to the order. It is refreshed on `lotUpdate` and on order change. |
| `custom.tankAssetId` (existing) | int or null | The selected tank. |
| `custom.submitting` (existing) | bool | True while Confirm runs. |

## Confirm state transitions (order)

```
Scheduled / In Progress --(all lots in tank)--> Closed
Scheduled / In Progress --(some lot failed)---> unchanged (retry allowed)
Closed --(Confirm again)--> ALREADY_CLOSED, nothing changed
```

## Result statuses of `confirmOrderReceipt`

| status | When | Page reaction |
|---|---|---|
| SUCCESS | All lots are in the tank and the order is Closed | Toast, then navigate to `/` |
| PARTIAL_TRANSFER | ≥1 lot not moved; the order is still open | Message lists the lots; stay on the page |
| CLOSE_FAILED | All lots are in the tank, but the status update failed | Message; stay; Confirm retries the close only |
| ALREADY_CLOSED / NOT_ELIGIBLE | The order is not Scheduled or In Progress | Message: return to the schedule |
| VALIDATION_ERROR | Tank not eligible, no lots, bad input | Message |
| CONFIGURATION_ERROR / AUTHENTICATION_ERROR / ERROR | Missing Transfer operation, no user, unexpected error | Message; logged |
