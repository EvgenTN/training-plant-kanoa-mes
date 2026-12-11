# OLE payload for an existing lot event (T003)

**Source**: the `components/outputLotEventEditor` `custom.lotEventInfo` transform. For an existing lot event it returns the **full `getLotEvents({'lotEventId': id})` row**, which has all `mes.vwLotEvent` columns. The popup's inputs then edit these keys: `assetPath`, `assetTransportPath`, `comment`, `itemPath`, `itemUnitId`, `itemUnitName`, `lotEventQty`, `lotId`, `lotName`, `lotStateId`, `lotStateReasonId`, `tStamp` and `workOrderName`.

Location, transport and order are edited **by path or name**. The matching ids in the payload (`assetId`, `assetTransportId`, `workOrderId`) still hold the **original** values. They must therefore be resolved again for `updateLotEvent`.

| `updateLotEvent` key | Taken from |
|---|---|
| `lotEventId` | payload |
| `lotOperationEventId` | **table row** (the lot's own event, never the current one) |
| `lotId` | payload. If `lotName` changed and `lotId` did not: `getLots({'lotName'})`; if that finds nothing, `addLot({'lotName','itemId','itemUnitId'})`, as the serial branch does |
| `itemSourceId` | payload, else the row |
| `lotEventQty` | payload, converted with `float()` |
| `lotStateId`, `lotStateReasonId` | payload |
| `assetId` | the row's value if `assetPath` is unchanged, else `getAssets({'assetPath'})` (documented filter in `CoreAssetModule`); not found → error |
| `assetTransportId` | `None` if `assetTransportPath` is blank; the row's value if unchanged; else `getAssets({'assetPath'})` |
| `workOrderId` | `None` if `workOrderName` is blank; the row's value if unchanged; else `system.kanoa.order.getProductionOrders({'workOrderName'})` (documented filter); not found → error |
| `tStamp` | payload, else the row |
| `comment`, `shiftId` | payload, else the row |

**Not supported for earlier lots**: changing the item (`itemPath`) or the unit (`itemUnitId`). These belong to the lot, not the lot event, and `updateLotEvent` has no key for them. If either changed, the save is refused with a warning toast and the popup stays open. This is recorded as a deviation.
