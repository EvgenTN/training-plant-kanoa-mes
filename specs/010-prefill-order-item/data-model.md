# Data Model: Prefill Output Lot Item From Order

**Feature**: [spec.md](./spec.md) | **Plan**: [plan.md](./plan.md) | **Research**: [research.md](./research.md)

This feature adds no tables, columns or new script modules. It reads existing KanoaMES records through `system.kanoa.*` APIs and changes only view state in the three project-local views.

## MES records (existing, read or written through Kanoa APIs)

| Entity | Key fields used | Read via | Written via | Notes |
|--------|-----------------|----------|-------------|-------|
| Production Order | `workOrderId`, `workOrderName`, `itemId`, `itemName` (shown as `material`), `itemUnitId`, `targetQty` | `custom.ops.receiving.getReceivingOrder` (which uses `system.kanoa.order.*`) | — | Already loaded into `training/receiveMaterial.custom.order`. It supplies the item identity used for the default. It does not contain `itemPath`. |
| Item | `itemId`, `itemName`, `itemPath`, `enabled` | `system.kanoa.item.getItems({'itemId': <id>, 'enabled': True})` | — | Resolved inside the popup binding to obtain the path used by the Item label and selector. `itemPath` is the readable description shown to the operator. |
| Item link list | `custom.lotItemLinks` (list of allowed item paths) | existing view state of `components/outputLotEventEditor` | — | If non-empty, an item whose path is not in the list is not selectable in the item tree and must not be used as a default. |
| Lot Operation Event | `lotOperationEventId`, `lotOperationId`, `assetId`, `tStamp` | `system.kanoa.lot.getLotsForLotOperationEvent` | `system.kanoa.lot.executeLotOperation` | Created by the first saved output lot; unchanged by this feature. |
| Lot Event (output) | `lotEventId`, `lotId`, `lotName`, `itemId`, `itemPath` (view state only), `itemUnitId`, `lotEventQty`, `lotStateId`, `assetId`, `tStamp`, `workOrderId`, `workOrderName` | `system.kanoa.lot.getLotEvents` | `executeLotOperation` (existing save flow) | `itemId` is required for Save. `itemPath` is display state derived from the item record, not a stored lot field in this flow. |

### Validation rules

- **Default source**: the item default is the `itemId` of the order currently open on Receive Material (FR-001, FR-006).
- **Selectability**: the default is applied only when an enabled item row exists and, when `custom.lotItemLinks` is non-empty, its path is in that list (FR-005).
- **New lots only**: the default is applied only when `lotEventInfo['lotEventId'] is None`; an existing lot keeps its stored item (FR-007).
- **Identity, not text**: the default sets `itemId` from the item row, so an unchanged save records the selected item rather than a display string (FR-002).
- **Display**: the same row supplies `itemPath` for the label and for the tree selector's `values.path` (FR-003).
- **Operator override**: the selection stays editable; a selection made through `outputLotItemSelected` replaces the default (FR-004).
- **No write on open**: opening the popup applies view-state defaults only; nothing is persisted until the existing Save message succeeds (FR-009).
- **No other defaults change**: serialization, location, order number, unit and permission checks are untouched (FR-008).

## View state

### `training/receiveMaterial`

| Property | Kind | Change |
|----------|------|--------|
| `custom.order` | existing custom prop | already contains `itemId`; source of the new default |
| Embedded `components/lotOperationEditor` `props.params.itemId` | **new** binding | bound to `view.custom.order.itemId`; nullable |

### `components/lotOperationEditor`

| Property | Kind | Change |
|----------|------|--------|
| `params.itemId` | **new** input param, default `null` | receives the order item identity |
| Output Lots `btnAddLotEvent-1` `onActionPerformed` | existing event script | adds `itemId` to the popup `params.value` |
| Output Lots `btnEditLotEvent-1` `onActionPerformed` | existing event script | unchanged; no item default is passed |

### `components/outputLotEventEditor`

| Property | Kind | Change |
|----------|------|--------|
| `params.value.itemId` | optional key | read only for a new lot; absent/null/0 is a no-op |
| `custom.lotEventInfo` | binding transform | inside the new-lot guard: resolve enabled item row, set `itemId` and `itemPath` when valid |
| `evTreeSelector.props.params.values.path` | binding | bound to `view.custom.lotEventInfo.itemPath` so the picker reflects the default |
| root `outputLotItemSelected` handler | existing message handler | unchanged; still writes `itemId`/`itemPath` on manual selection |
| `btnSave` and `root.saveLotOperation()` | existing flow | unchanged; Save still requires `itemId` and the existing non-null fields |

## State transitions (one new lot)

```text
[Receive Material open for order]
        | custom.order.itemId available
        v
[Embedded editor receives itemId param]
        | operator selects + (asset must already be chosen)
        v
[Popup opens] -- lotEventId is None --> [resolve enabled item by itemId]
        |                                      |
        | no item / not selectable             | valid item row
        v                                      v
[Item empty, operator picks manually]   [itemId + itemPath prefilled,
                                         selector path bound]
        |                                      |
        +------------------+-------------------+
                           v
                  [operator may change Item]
                           v
                     [Save unchanged or edited]
                           v
              [lot recorded; edit flow unaffected]
```

## Out of scope

- Changing the unit default or any other field default.
- Adding `itemPath` to the order summary script module.
- Changing the save handshake, permission model or Output Lots table.
- Changing vendor views in `kanoaAPP` or any screen other than the Receive Material flow.
