# Implementation Plan: Prefill Output Lot Item From Order

**Branch**: `010-prefill-order-item` (spec folder; work is currently on `main`) | **Date**: 2026-12-14 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `/specs/010-prefill-order-item/spec.md`

**Note**: This template is filled in by the `/speckit-plan` command; its definition describes the execution workflow.

## Summary

Default the Item field of `components/outputLotEventEditor` to the item of the order opened on `training/receiveMaterial`, when the editor is started with **+** in the Output Lots table.

The approach uses only the existing chain of project-local Perspective views:

1. `receiveMaterial` already holds `custom.order` with `itemId`. Pass it to the embedded `components/lotOperationEditor` as an optional input param.
2. The lot operation editor adds it to the popup `params.value` of the existing **+** action.
3. The output lot editor's existing `custom.lotEventInfo` binding resolves the enabled item row and sets `itemId`/`itemPath` inside the same new-lot guard that already handles `workOrderName` and `serialName`.
4. The tree selector's `values.path` is bound to the resolved `itemPath` so the picker shows the same selection.

No new view, script function, script module, message, schema change or MES write is added. Editing an existing lot, other defaults and all other screens keep their current behaviour.

## Technical Context

**Language/Version**: Ignition Perspective view JSON; inline Jython 2.7 transforms and event scripts (Ignition 8.3.10)

**Primary Dependencies**: KanoaMES 1.15.11 `system.kanoa.item.getItems`, `system.kanoa.utilities.convertDatasetRowToJSON`, `system.kanoa.utilities.formatPath`, plus the existing lot and serial APIs used by the editors

**Storage**: KanoaMES SQL Server data accessed through `system.kanoa.*` APIs only. No schema change; no direct SQL.

**Testing**: `python3 -m json.tool` on each changed view, plus the manual Gateway scenarios in [quickstart.md](./quickstart.md). No automated Perspective harness exists.

**Target Platform**: Perspective session on the local Docker Compose Gateway, project `kanoaCustomCore` (inherits `kanoaAPP`)

**Project Type**: Ignition Perspective configuration change

**Performance Goals**: The Item default is visible as soon as the popup opens; at most one filtered item lookup per opening, with no perceptible delay in the manual check.

**Constraints**:
- `kanoaAPP` is not touched.
- `itemId` is optional; absent or empty input is a no-op, so other callers of the popup are unchanged.
- The default applies only when `lotEventId` is null; edit flows keep the lot's stored item.
- No new custom component or method is created (Constitution VI).
- Tab indentation in inline scripts; no Python 3-only syntax.

**Scale/Scope**: 3 existing view files and their `resource.json` export metadata; one operator flow on one screen.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| # | Principle | Status | Evidence |
|---|-----------|--------|----------|
| I | Version-controlled Gateway state | ✅ Pass | All edits are to files under `services/ignition/projects/kanoaCustomCore`, including sibling `resource.json` metadata. No Designer-only state is required; the quickstart verifies via JSON checks and the running Gateway. |
| II | Project boundaries | ✅ Pass | Changes stay in the `kanoaCustomCore` copies `training/receiveMaterial`, `components/lotOperationEditor` and `components/outputLotEventEditor`. No `kanoaAPP` view is edited, no inherited resource is duplicated, and no vendor path is overridden. |
| III | Jython 2.7 / Ignition API | ✅ Pass | Only inline transforms and event scripts in the existing style, using tab indentation and Kanoa/Java APIs already present in these views. |
| IV | API-first, idempotent | ✅ Pass | Item identity comes from the order already loaded by `custom.ops.receiving.getReceivingOrder`; display data is read with `system.kanoa.item.getItems`. No write occurs until the operator saves the lot through the existing flow, and the save guard against duplicates is unchanged. |
| V | Verifiable, observable | ✅ Pass | [quickstart.md](./quickstart.md) gives JSON validation plus Gateway scenarios V1–V10 with expected results. No new mutating script module is added that would require a named logger. |
| VI | Kanoa-first, no new custom components or methods | ✅ Pass, renewed approval recorded below | No new view, script function or module is added: only inline binding configuration in already-existing custom views. The extended scope of those copies is approved in the section below. |

### Kanoa-first evaluation and renewed approval (Principle VI)

**Requirement**: A lot started with **+** from Receive Material must show the opened order's item without the operator selecting it; editing an existing lot must still show that lot's own item.

**Native assets evaluated**:

| Native asset | Why it is not sufficient as is |
|--------------|-------------------------------|
| `kanoaAPP` `kanoa/mes/lots/outputLotEventEditor` | Has no input for an item default, and `kanoaAPP` is vendor-managed and must not be edited (Principle II). |
| `kanoaCustomCore/components/outputLotEventEditor` (the already-approved copy) | Its binding consumes only `workOrderName` and `serialName`; it has no item default. Extending this existing copy is the smallest change. |
| `system.kanoa.item.getItems`, `system.kanoa.utilities.convertDatasetRowToJSON`, `system.kanoa.utilities.formatPath` | Already used in these views and in the repository; they cover the item lookup and display with no new method. |
| Perspective params, property bindings and the existing tree selector `values.path` input | Cover the propagation and visible preselection without new components. |

**Proposal**: Keep the existing project copies as an approved deviation and extend them only with the optional `itemId` param and binding changes documented in [contracts/view-interfaces.md](./contracts/view-interfaces.md). With the new param absent, the copies behave as before.

**Maintenance cost**: On each KanoaMES upgrade, compare the three copies with their vendor counterparts and carry forward vendor fixes together with the feature-005, 007 and 010 changes; re-run the quickstart checks.

**Approval**: ☑ Renewed approval recorded by the project owner on 2026-12-14 in the feature request captured by spec 010, for the scope described in this plan and [contracts/view-interfaces.md](./contracts/view-interfaces.md). The copies were previously approved on 2026-12-11 in plans 005 and 007. Any extension beyond this scope requires renewed approval.

## Project Structure

### Documentation (this feature)

```text
specs/010-prefill-order-item/
├── plan.md                    # This file (/speckit-plan output)
├── research.md                # Phase 0: decisions R1–R7
├── data-model.md              # Phase 1: MES records and view state
├── quickstart.md              # Phase 1: validation scenarios V1–V10
├── contracts/
│   └── view-interfaces.md     # Phase 1: view param and selection contract
├── checklists/requirements.md
└── tasks.md                   # Phase 2 (/speckit-tasks) - NOT created by /speckit-plan
```

### Source Code (repository root)

```text
services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/
├── components/
│   ├── lotOperationEditor/
│   │   ├── view.json          # declare itemId; add it to the + popup params
│   │   └── resource.json      # export metadata
│   └── outputLotEventEditor/
│       ├── view.json          # item default in lotEventInfo; selector path binding
│       └── resource.json      # export metadata
└── training/
    └── receiveMaterial/
        ├── view.json          # bind embedded itemId from view.custom.order.itemId
        └── resource.json      # export metadata
```

**Structure Decision**: Three existing Perspective views in `kanoaCustomCore` are edited, together with their sibling `resource.json` export metadata. No resources are added in `KANOA_SCRIPTS`, `KANOA_SCRIPTS` hook modules or `kanoaAPP`.

## Implementation outline (per file)

1. **`training/receiveMaterial/view.json`**
   1. On the embedded `components/lotOperationEditor`, add `props.params.itemId` bound to `view.custom.order.itemId` using the same `propConfig` binding pattern as `orderNumber` and `workOrderId`.
2. **`components/lotOperationEditor/view.json`**
   1. Declare input param `itemId` with default `null`, alongside `orderNumber`, `serialName` and `workOrderId`.
   2. In `btnAddLotEvent-1` `onActionPerformed`, add `itemId: self.view.params.itemId` to the `params.value` dict passed to `components/outputLotEventEditor`.
   3. Leave the pencil/edit `btnEditLotEvent-1` popup params unchanged.
3. **`components/outputLotEventEditor/view.json`**
   1. In the `custom.lotEventInfo` binding transform, inside the existing `if lotEventInfo['lotEventId'] is None:` block, read optional `itemId` from `params.value`.
   2. When `itemId` is set, read an enabled item row with `system.kanoa.item.getItems({'itemId': itemId, 'enabled': True})` and `convertDatasetRowToJSON(..., 0)`. If a row exists and its `itemPath` is allowed by `custom.lotItemLinks` when that list is non-empty, set `lotEventInfo['itemId']` and `lotEventInfo['itemPath']` from the row; otherwise leave them unset.
   3. Bind `evTreeSelector.props.params.values.path` to `view.custom.lotEventInfo.itemPath`.
   4. Leave `outputLotItemSelected`, the save validation and all other fields untouched.
4. **Export metadata**: update `lastModificationSignature` and `lastModification` in each of the three sibling `resource.json` files to match the Designer/export state, leaving `scope`, `version`, `overridable` and `files` unchanged.

## Risks

| Risk | Mitigation | Check |
|------|------------|-------|
| The order's item is disabled or excluded by `lotItemLinks`, so the default would be unselectable | Resolve with `enabled: True` and respect `lotItemLinks`; clear the default when no valid row exists. | V5, V6 |
| The edit popup receives the order default and overwrites the stored item | Apply the default only inside the existing `lotEventId is None` guard; do not pass `itemId` from the edit button. | V7 |
| `itemPath` label and selector selection disagree | Bind the selector's `values.path` to the same `lotEventInfo.itemPath` used by the label. | V1, V3 |
| Other callers of the popup regress when `itemId` is absent | Treat the param as optional and no-op on missing, null or zero values. | V8 |
| Item default changes the unit or other receiving defaults | Only `itemId`/`itemPath` are written; no other field in `lotEventInfo` is touched. | V9 |
| Export metadata is left stale | Update each sibling `resource.json` with the view change and verify in the diff. | V10 |

## Post-design Constitution Check (re-evaluation)

The Phase 1 design does not change the gate result. No new component, script function, module, message, table or direct data write was introduced. The item lookup uses an existing Kanoa API inline in the already-existing binding, the default is scoped to the new-lot branch, and the changed resources remain in `kanoaCustomCore`. All six principles still pass; the renewed Principle VI approval above covers the extended scope.

## Complexity Tracking

| Violation / deviation | Why needed | Simpler alternative rejected because |
|-----------------------|------------|-------------------------------------|
| Extending the project copies of three receiving views (Principle VI renewed approval; Principle II copied resources) | The vendor output lot editor has no item-default input, cannot be edited, and the receiving copies already own the other receiving defaults. | Using the vendor view unchanged cannot satisfy FR-001–FR-003. Creating a new editor would be a larger fork with higher upgrade cost. The change is limited to optional params and inline binding configuration. |

## Kanoa upgrade note

After any KanoaMES upgrade, compare `kanoaCustomCore` `components/lotOperationEditor` and `components/outputLotEventEditor` with `kanoaAPP` `kanoa/mes/lots/lotOperationEditor` and `kanoa/mes/lots/outputLotEventEditor`, and `training/receiveMaterial` with its vendor counterpart if one exists. Carry vendor fixes into the copies while keeping the feature-005, 007 and 010 changes listed in [contracts/view-interfaces.md](./contracts/view-interfaces.md). Then re-run quickstart V1–V10.
