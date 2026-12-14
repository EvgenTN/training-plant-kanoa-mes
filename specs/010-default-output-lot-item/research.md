# Research: 010 Default the Output Lot Item and Unit to the Order's

All facts below were checked against the repository and the local `kanoa` database on 2026-12-14.

## R1. How "+" opens the editor today

- `training/receiveMaterial` embeds `components/lotOperationEditor` (LOE). Two params are bound: `orderNumber` ← `view.custom.order.orderNumber` and `workOrderId` ← `view.custom.order.workOrderId`.
- The LOE Output Lots **+** button opens `components/outputLotEventEditor` (OLE) as popup `outputLotEditor` with `params.value`:
  `{lotEventId: None, lotOperationEventId, lotId, lotOperationId, assetId, serialName: params.serialName, workOrderName: params.orderNumber}`.
- The pencil (edit) button passes only `lotEventId`, `lotOperationEventId`, `lotId` and `lotOperationId`, with no defaults.
- The OLE binding `custom.lotEventInfo` (on `view.params.value`) already applies optional defaults, but only for a new event (`lotEventInfo['lotEventId'] is None`): `workOrderName` when non-empty, and a `serialName` preview. Keys that are absent keep vendor behavior. Feature 005 added this pattern, and this feature extends it.

## R2. Source of the order's item and unit

- `view.custom.order` on Receive Material is `getReceivingOrder(...)['data']['order']`, shaped by `custom.ops.receiving._orderSummary`. It already holds `itemId`, `material` (item name), `itemUnitId` and `unitName`. No script change is needed.
- DB sample: order `0001` → itemId 1 (Corn Syrup), itemUnitId 11 (kg); `Rcv01` → itemId 4 (Sugar), kg; `RCV002` → itemId 1, kg.

**Decision**: pass the ids `itemId` and `itemUnitId`, not names or paths, from Receive Material → LOE → OLE. OLE resolves them with the native APIs `system.kanoa.item.getItems({'itemId': …, 'enabled': True})` and `getItemUnits({'enabled': True})`. Both call styles are already used in `kanoaAPP`.

**Rationale**: the ids are stable keys (constitution IV). Resolving inside OLE also checks the enabled state, which covers FR-006 and the FR-005 fallback.

## R3. Showing the default like a manual pick (FR-007)

- The Item row has two parts:
  - **`lblItemPath`** shows `formatPath(lotEventInfo.itemPath)`.
  - **`evTreeSelector`**, the vendor `kanoa/core/templates/selectors/tree/selector`, is shown only for a new event. On a pick it sends `outputLotItemSelected`, and the handler sets `itemId` and `itemPath` but leaves the unit alone.
- The vendor selector supports a preset: `params.values.path`. On change, its `custom.params` onChange finds the node whose `treePath` column (default `path`) equals that value. It then calls its own `sendUpdate`, which marks the node selected and sends the `msgHandler` message, exactly like a click. If `path` becomes empty, it sets `setPath` and stops.

**Decision**:
- Set `itemId` and `itemPath` in the `lotEventInfo` transform (R1 pattern), so `lblItemPath` and Save see them at once.
- Bind `evTreeSelector.props.params.values.path` to `view.custom.lotEventInfo.itemPath`, so the selector shows the same node as selected.

**Loop check**:
- **Manual pick of X**: a message sets itemPath = X, the binding sets path = X, and the selector re-sends X once. The handler writes the same values, so nothing changes and the chain stops.
- **Clear**: the message sets itemPath = None, then path = None, and the selector's `setPath` guard stops it.

**Data check**: Receive has no rows in `mes.vwLotOperationItemLink`, so the selector lists all enabled items. Every order item is present: `Training Plant\RM\Liquid\Corn Syrup`, `...\Dry Bulk\Sugar`, and so on. When item links exist and the order's item is not among them, the selector finds no node and silently skips (vendor code: "Might be set to a value that is not selectable"). The label and Save still carry the default, which matches the spec's edge case.

**To verify during implementation**: in the `getItems` dataset, `itemPath` equals `path`. The handler stores `itemPath` and the selector matches on `path`. If they differ, bind `values.path` to the `path` value looked up in the transform.

**Alternatives considered**:
- Send `outputLotItemSelected` from an OLE `onStartup` script: this races with the `lotEventInfo` binding, which may overwrite it.
- Only set the label and not the selector: this fails FR-007, because the selector would show empty while an item is set.

## R4. Unit (FR-005)

- `ddUnits` is bound two-way to `lotEventInfo.itemUnitId`. Today a new event defaults to `units`. Picking an item does not change the unit.

**Decision**: in the same new-event block, apply `itemUnitId` only if the item default was applied and the id is an enabled unit. Otherwise keep `units`. Unit 11 (kg) is enabled.

## R5. Edit and other callers unchanged (FR-003, FR-004)

- The defaults apply only inside `if lotEventInfo['lotEventId'] is None`, the existing new-event block, and only when the keys are present and non-empty. The pencil action and any other caller pass no `itemId`, so they are unaffected.
- The LOE gets two new optional input params, `itemId` and `itemUnitId`, both null by default. With them null, the "+" payload carries `None`, and OLE ignores it.
- Other users of LOE/OLE in the repo: only `training/receiveMaterial` embeds LOE, and only LOE opens OLE.

## R6. Principle VI: renewed approval needed

The two components are project copies approved in feature 005 (2026-12-11) "for the scope described in that plan", which covered order number, serial and location defaults. Adding item and unit defaults extends them beyond that scope, so the constitution requires renewed approval before implementation. The request is in plan.md.

**Native assets evaluated**:
- The vendor `kanoa/mes/lots/outputLotEventEditor` has no default-item input. It is vendor-managed and must not be edited.
- The vendor tree selector's `path` preset is used as is (R3).
- `system.kanoa.item.getItems` and `getItemUnits` are used for the lookups.
- No new view, script module or function is created.
