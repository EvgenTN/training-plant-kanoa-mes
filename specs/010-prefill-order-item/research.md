# Research: Prefill Output Lot Item From Order

**Feature**: [spec.md](./spec.md) | **Plan**: [plan.md](./plan.md)

Research resolved all technical unknowns. No unresolved clarification items remain.

## R1 — Carry only the item identity from the order

- **Decision**: `training/receiveMaterial` passes `view.custom.order.itemId` to the embedded `components/lotOperationEditor` as a new nullable input param `itemId`. The lot operation editor adds that value to the `params.value` dict of the **+** popup that opens `components/outputLotEventEditor`. No other item data is passed through the chain.
- **Rationale**: The order summary built by `custom.ops.receiving.getReceivingOrder` already exposes `itemId` and a display name (`material`) but no `itemPath`. `itemId` is the stable business identity the MES uses when an operator picks an item manually, so it is sufficient to select the same item. Adding fields to the order summary would require changing a script module and would create a new method-like behaviour, which the constitution discourages.
- **Alternatives considered**:
  - Pass `itemId`, `itemName` and `itemPath` from the order: rejected because the order has no `itemPath`, and item names are not stable identities.
  - Extend `_orderSummary()` in `custom/ops/receiving/code.py` to add `itemPath`: rejected because it adds a data-shaping change to a shared script module for a single view behaviour, and the popup can resolve the path with an API already used in the same view.
  - Have the popup call `getReceivingOrder` again by work order id: rejected because the order is already loaded on the parent screen and passing the id duplicates context the chain already carries.

## R2 — Resolve the display path inside the existing binding, with no new method

- **Decision**: Extend the existing `custom.lotEventInfo` binding transform in `components/outputLotEventEditor/view.json`. For a new lot with an `itemId` param, resolve the item row with `system.kanoa.item.getItems({'itemId': <id>, 'enabled': True})`, convert it with `system.kanoa.utilities.convertDatasetRowToJSON(..., 0)`, and set `lotEventInfo.itemId` and `lotEventInfo.itemPath` from that row. If no enabled row is found, or the resolved path is not in `custom.lotItemLinks` when that list is non-empty, leave the item unset so the operator selects manually.
- **Rationale**: This is the established in-repo pattern for `itemId` → `itemPath` (for example `kanoaAPP/.../scheduler/embedded/eventView/view.json` uses `getFieldValue('itemPath', system.kanoa.item.getItems({'itemId': ...}))`). `convertDatasetRowToJSON` is already used by this editor for lot events and serials. Filtering by `enabled` and respecting `lotItemLinks` matches the data source of the item selector, so the default cannot point at an item the operator cannot pick. Everything stays inside existing inline binding configuration: no new function, module, view or API call surface.
- **Alternatives considered**:
  - Use `getFieldValue('itemPath', ...)` instead of `convertDatasetRowToJSON`: equally valid; `convertDatasetRowToJSON` was chosen because the row also supplies `itemId`, and it is the form already used in this editor.
  - Add a shared item-lookup helper in `custom/ops` or `KANOA_SCRIPTS`: rejected under Principle VI because no reusable method is needed and it would create a fork to maintain.
  - Display only the order item name without resolving a path: rejected because the editor's label and selector work on paths; an unresolvable default would break the visible field.

## R3 — Apply the default only to new lots

- **Decision**: Put the item default inside the existing `if lotEventInfo['lotEventId'] is None:` block of the `custom.lotEventInfo` transform, next to the current `workOrderName` and `serialName` defaults. Do not change the pencil/edit popup params or handler.
- **Rationale**: That guard already distinguishes a lot started with **+** (`lotEventId: None`) from an existing lot opened for editing (`lotEventId` set). Editing must show the stored item, and this placement guarantees the order default cannot overwrite it.
- **Alternatives considered**:
  - Set `itemId` in a separate property binding: rejected because it would run for edits as well and would reintroduce the race the 005 plan avoided by injecting defaults inside the rebuild transform.
  - Add a new message handler: rejected as unnecessary; no new message is introduced.

## R4 — Preselect the tree selector from the resolved path

- **Decision**: Bind `evTreeSelector.props.params.values.path` to `view.custom.lotEventInfo.itemPath`. The message handler `outputLotItemSelected` keeps its current role as the writer of `itemId`/`itemPath`.
- **Rationale**: The tree selector already supports a `values.path` input and other project views use it to drive selection from view state. With the binding, the Item row shows the default both in its label and as the selected node in the picker. The selector is displayed only for new lots, so no edit UI is affected.
- **Alternatives considered**:
  - Leave the selector unbound and rely only on the label: rejected because the operator would see the item in the label but an empty selection in the picker, which is inconsistent with FR-003.
  - Pass a selection payload into the selector from the popup params: rejected because the editor's established source of truth is `custom.lotEventInfo`, and the selector data may be filtered by `lotItemLinks`.

## R5 — Backward compatibility

- **Decision**: Treat `itemId` as optional. If the key is missing, null or zero, no item default is applied and the editor behaves exactly as today. No existing param name, message name or save payload changes.
- **Rationale**: The same popup is reached from flows that do not pass receiving context. Silent no-op on absent input is the pattern already used for `workOrderName` and `serialName`.
- **Alternatives considered**: Required param with an error when missing: rejected because it would break other callers and contradict FR-005.

## R6 — Constitution gate and approval record

- **Decision**: No new Perspective view, script function or script module is added. The change is inline binding configuration in three already-existing `kanoaCustomCore` views. Renewed approval for extending the already-approved receiving copies is recorded in [plan.md](./plan.md), consistent with specs 005 and 007.
- **Rationale**: Principle VI prohibits new custom components or methods without prior explicit approval and requires renewed approval for extending an approved component beyond its documented purpose. This feature stays inside the receiving-editor copies and uses native KanoaMES APIs and Perspective params for the behaviour.
- **Alternatives considered**:
  - Use the untouched vendor `kanoa/mes/lots/outputLotEventEditor`: rejected because it has no item-default input and `kanoaAPP` is vendor-managed and must not be edited.
  - Create a new receiving-specific output lot editor: rejected as a larger fork with higher upgrade cost.

## R7 — Verification and export metadata

- **Decision**: Validate changed JSON with `python3 -m json.tool` and exercise the flow manually on the local Gateway with order `Rcv01` (used by spec 007). Update the sibling `resource.json` last-modification signature/timestamp for every changed view, matching prior commits, and leave `scope`, `version`, `overridable` and `files` unchanged.
- **Rationale**: No automated Perspective test harness exists in this repo. Prior view changes updated `resource.json` metadata alongside `view.json`, and the constitution requires a documented verification path.
- **Alternatives considered**: Automated browser test: rejected as out of scope for this change; no harness exists. Hand-editing only `view.json` without export metadata: rejected as inconsistent with repository practice.

## Resolved technical context

All technical unknowns are resolved by R1–R5: the source value is `order.itemId`; the display path is resolved with an existing Kanoa item lookup; the default is guarded by the new-lot condition; absent input is a no-op; and no new custom component or method is introduced.
