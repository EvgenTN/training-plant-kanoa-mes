# Contract: Receiving Script Module

**Path**: `custom.ops.receiving`, in project `kanoaCustomCore`. Projects that inherit from it can call it.
**Replaces**: `kanoaScripts.custom.ops.receiving`, in project `KANOA_SCRIPTS`, which is removed.
**Scope**: Gateway scripts and Perspective session scripts (resource scope `A`).

Only the path changes. Each function keeps the same name, arguments, return value and messages as
before the move. Every function except `getLogger` returns the `makeResult` dictionary:
`{'status': str, 'message': str, 'data': dict|None}`.

| Function | Arguments | Called from |
|---|---|---|
| `getLogger()` | none | all receiving views |
| `getScheduledReceivingOrders(startDate, endDate)` | dates | receivingOrdersSchedule views |
| `getReceivingOrder(workOrderId)` | int | receivingOrdersSchedule views, receiveMaterial |
| `getReceivingAssets()` | none | receiveMaterial, pendingTransfers |
| `getReceivedQtyForOrder(workOrderId)` | int | receiveMaterial, receivingOrdersSchedule |
| `receiveOrder(workOrderId, actualQtyKg, truckAssetId, tankAssetId, authUser)` | | receiveMaterial |
| `getPendingTransfers()` | none | pendingTransfers |
| `retryTransfer(lotId, tankAssetId, authUser, truckAssetId=None)` | | pendingTransfers |
| `confirmOrderReceipt(workOrderId, tankAssetId, authUser)` | | receiveMaterial |
| `getReceivingConfiguration(serialName=None)`, `checkReceiptAttempt(workOrderId, lotName)` | | module-internal (public name kept) |

## Changes visible to callers

- **Logger name**: the module now logs as `custom.ops.receiving` instead of `kanoaScripts.receiving`. Gateway log filters must be updated.
- **Availability**: only `kanoaCustomCore` and the projects that inherit from it, currently `kanoaCustom`, can call the module. `kanoaMES`, `kanoaTablet`, `kanoaMobile` and `kanoaMarquee` cannot.
