# Contract: View Interfaces for 010

This extends the 005 contract (`specs/005-receive-lot-operation-editor/contracts/view-interfaces.md`). Everything below is optional. With the new values null or absent, every view behaves as before.

## C1. `components/lotOperationEditor`: new input params

| Param | Type | Default | Meaning |
|---|---|---|---|
| `itemId` | int or null | `null` | The order's item, passed on to the output lot editor for new lots |
| `itemUnitId` | int or null | `null` | The order's unit, passed on with `itemId` |

**Bindings in `training/receiveMaterial`** (same style as `orderNumber`):
- `props.params.itemId` ← `view.custom.order.itemId`
- `props.params.itemUnitId` ← `view.custom.order.itemUnitId`

## C2. LOE Output Lots "+" → `components/outputLotEventEditor` `params.value`

The existing keys are unchanged. Two keys are added:

| Key | Source |
|---|---|
| `itemId` | `self.view.params.itemId` |
| `itemUnitId` | `self.view.params.itemUnitId` |

The pencil (edit) action does not change and does not pass these keys.

## C3. OLE `custom.lotEventInfo`: new-event defaults

These apply only when `lotEventInfo['lotEventId'] is None`, after the existing asset, order and serial defaults.

| Input | Condition | Effect |
|---|---|---|
| `value['itemId']` | present, not None, `lotEventInfo['itemId']` empty, and `getItems({'itemId': id, 'enabled': True})` returns a row | set `lotEventInfo.itemId` and `lotEventInfo.itemPath` from that row |
| `value['itemUnitId']` | the item default was applied, and the id is in `getItemUnits({'enabled': True})` | set `lotEventInfo.itemUnitId`. Otherwise keep the `units` default. |

Any lookup failure leaves the vendor defaults in place and shows no toast (FR-006).

## C4. OLE `evTreeSelector`

- `props.params.values.path` ← `view.custom.defaultItemPath`. This preselects the node with the vendor selector's own preset.
- New OLE `custom.defaultItemPath`: a property binding on `view.params.value`. It returns `getItems({'itemId', 'enabled': True})` row `path` for a new event with an `itemId`, and `None` otherwise. It is read-only from the params, so the selector never loops with the editor. This was changed during implementation (T007/T010); see `evidence/static-checks.md`.
- `msgHandler` (`outputLotItemSelected`), `data` and the handler itself are unchanged.
