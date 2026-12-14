# Data Model: 010

No schema, table or Kanoa configuration changes. Lots are saved through the existing LOE `sendOutputLotEvent` → Kanoa path, with whatever item and unit the editor shows at save time.

## Values passed along

| Value | Source | Through | Used in |
|---|---|---|---|
| `itemId` | `receiveMaterial.custom.order.itemId` (`mes.workOrder.itemId`) | LOE `params.itemId` → OLE `params.value.itemId` | `lotEventInfo.itemId`, saved on the lot and lot event |
| `itemPath` | `getItems({'itemId', 'enabled': True})` in OLE | — | `lblItemPath` text and tree selector preset |
| `itemUnitId` | `receiveMaterial.custom.order.itemUnitId` | LOE `params.itemUnitId` → OLE `params.value.itemUnitId` | `lotEventInfo.itemUnitId`, saved on the lot and lot event |

## Rules

- The defaults apply only to a new output lot event, where `lotEventId` is None.
- The item default requires an enabled item. The unit default requires both the item default and an enabled unit.
- The operator's later choices replace the defaults. Save uses the current `lotEventInfo`.
- Current local data: order items 1 (Corn Syrup) and 4 (Sugar), unit 11 (kg). All are enabled.
