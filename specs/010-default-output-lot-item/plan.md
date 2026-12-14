# Implementation Plan: Default the Output Lot Item and Unit to the Order's

**Branch**: `010-default-output-lot-item` | **Date**: 2026-12-14 | **Spec**: [spec.md](spec.md)
**Input**: Feature specification from `specs/010-default-output-lot-item/spec.md`

## Summary

When the operator presses **+** in Output Lots on Receive Material, the Output Lot Event Editor
opens with **Item** set to the order's item and **Unit** set to the order's unit. The operator can
still change either before saving.

The order's `itemId` and `itemUnitId`, already loaded on Receive Material, are passed as two new
optional params: Receive Material → Lot Operation Editor → the "+" popup params → Output Lot Event
Editor. There they are applied in the existing new-event defaults block, the one that already
handles order number and serial, after a check against enabled items and units. The item selector
shows the same node as selected through the vendor tree selector's own `path` preset.

Edit mode, the other callers and the saving logic do not change.

## Technical Context

**Language/Version**: Jython 2.7 (Ignition 8.3.10), Perspective view JSON
**Primary Dependencies**: KanoaMES 1.15.11 `system.kanoa.item.getItems` and `getItemUnits`, and the vendor view `kanoa/core/templates/selectors/tree/selector` (used through its `path` input, unchanged)
**Storage**: SQL Server `kanoa`, read-only lookups. Saving keeps the existing path. No schema change.
**Testing**: static checks (JSON parse, Jython compile, diff guards) and manual Perspective scenarios V1–V8 ([quickstart.md](quickstart.md))
**Target Platform**: local Ignition Gateway (Podman), Perspective session in `kanoaCustom` (inherits `kanoaCustomCore`)
**Project Type**: Ignition project resources (3 Perspective views)
**Performance Goals**: the editor opens with no noticeable delay; the lookups add 2 small API reads
**Constraints**: Kanoa-first (VI); no edits to `kanoaAPP`; defaults apply to new events only; no message loop between the selector and the editor
**Scale/Scope**: 3 views; about 4 bindings or params and about 15 lines of transform script

## Constitution Check

*Checked before Phase 0 and again after Phase 1.*

| Principle | Status | Notes |
|---|---|---|
| I. Version-controlled state | ✅ | Only repository files change. The Gateway restart loads them. |
| II. Project boundaries | ✅ | Changes are in `kanoaCustomCore`, the home for client code under constitution 1.2.0. `kanoaAPP` is untouched; the vendor selector is used through its params. |
| III. Jython 2.7 | ✅ | The transform follows existing style (tabs, `has_key`). It is compiled with the Gateway's Jython. |
| IV. API-first, idempotent | ✅ | Only `system.kanoa.item.*` reads; lookups use stable ids. Saving does not change. |
| V. Verifiable, observable | ✅ | Quickstart S1–S4 and V1–V8. No new mutating script, so the existing logging still applies. |
| VI. Kanoa-first | ✅ Approved 2026-12-14 | The change extends two approved component copies beyond their 005 scope. Renewed approval is recorded below. |

### Principle VI: native assets evaluated and approval request

**Requirement**: a new output lot added from Receive Material starts with the order's item and unit (FR-001, FR-005, FR-007).

| Need | Native asset evaluated | Sufficient? |
|---|---|---|
| Default the item in the output lot editor | Vendor `kanoa/mes/lots/outputLotEventEditor` | No. It has no default-item input, and it is vendor-managed. |
| Default the item in the project copy | `components/outputLotEventEditor`: the existing optional-default block from 005 | Yes, extended with 2 keys |
| Pass the order's values to the editor | `components/lotOperationEditor`: the existing "+" params and the `orderNumber` pattern | Yes, extended with 2 optional params |
| Show the item as selected | Vendor tree selector `params.values.path` preset | Yes, used as is |
| Look up item and unit | `system.kanoa.item.getItems`, `getItemUnits` | Yes |

**Proposal**: extend the project copies `components/lotOperationEditor` and
`components/outputLotEventEditor` with the optional params and behavior in
[contracts/view-interfaces.md](contracts/view-interfaces.md) (C1–C4), and add two bindings on
`training/receiveMaterial`. With the new params null, both components behave as they do today.

- **New code**: no new component, view, module or function.
- **Maintenance**: the change is reviewed together with the 005 deltas at each KanoaMES upgrade.

**Approval**: ☑ Approved by the project owner on 2026-12-14, in the planning conversation, for the C1–C4 scope in [contracts/view-interfaces.md](contracts/view-interfaces.md) only. Any extension beyond that scope requires renewed approval.

## Project Structure

### Documentation (this feature)

```text
specs/010-default-output-lot-item/
├── spec.md
├── plan.md                         # this file
├── research.md                     # R1–R6
├── data-model.md
├── quickstart.md                   # S1–S4, V1–V8
├── contracts/view-interfaces.md    # C1–C4
├── checklists/requirements.md
└── tasks.md                        # /speckit-tasks
```

### Source Code (repository root)

```text
services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/
├── training/receiveMaterial/view.json          # C1: bind LOE params itemId, itemUnitId
├── components/lotOperationEditor/view.json     # C1: 2 optional params; C2: "+" passes them
└── components/outputLotEventEditor/view.json   # C3: lotEventInfo new-event defaults; C4: selector path binding
```

**Structure Decision**: edits only, all in `kanoaCustomCore` views. Follow the 005–008 JSON editing
rules: Gson-compatible serialization, sorted keys, 2-space indent, no trailing newline. Check that a
round trip leaves each file byte-identical before editing.

## Implementation Approach

1. **C1, Receive Material**: add `propConfig` bindings `props.params.itemId` ← `view.custom.order.itemId` and `props.params.itemUnitId` ← `view.custom.order.itemUnitId` on the embedded LOE, using the same binding shape as `orderNumber`.
2. **C1, LOE params**: add `params.itemId: null` and `params.itemUnitId: null`, each with `propConfig` `paramDirection: input, persistent: true`.
3. **C2, LOE "+" script**: add `'itemId': self.view.params.itemId, 'itemUnitId': self.view.params.itemUnitId` to `params['value']`.
4. **C3, OLE `custom.lotEventInfo` transform**: inside the `if lotEventInfo['lotEventId'] is None:` block, after the serial default:
   - read `itemId` with `value.has_key` (guarded);
   - if it is not None and `lotEventInfo['itemId']` is empty, look up the enabled item and set `itemId` and `itemPath`;
   - then check `itemUnitId` against the enabled units and set it.
5. **C4, OLE `evTreeSelector`**: add a `propConfig` binding `props.params.values.path` ← `view.custom.lotEventInfo.itemPath`. Check that `itemPath` equals the selector's `path` column (R3).
6. Run the static checks, restart the Gateway (ask first), then run V1–V8.

## Risks

| Risk | Mitigation |
|---|---|
| Selector ↔ editor message loop | Values converge after at most one extra message (R3 loop check); V8 watches the log |
| The binding on `values.path` replaces the static `values` object | Bind only the sub-property `props.params.values.path`. The static `values` keys stay. Check in V1 that the tree still lists items. |
| `itemPath` ≠ selector `path` format | Check during step 5; fall back to binding the looked-up `path` |
| An existing lot is edited with the default | The defaults sit only in the new-event block; V6 |

## Complexity Tracking

| Violation | Why Needed | Simpler Alternative Rejected Because |
|---|---|---|
| Extending the approved component copies beyond the 005 scope (Principle VI renewed approval) | The vendor editor has no default-item input and must not be edited | Leaving the item manual fails FR-001. A new component would be a larger fork. |
