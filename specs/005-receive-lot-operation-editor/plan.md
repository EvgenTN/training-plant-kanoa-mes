# Implementation Plan: Receive Lot Operation Editor

**Branch**: `005-receive-lot-operation-editor` (spec folder; work is currently on `main`) | **Date**: 2026-12-11 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `/specs/005-receive-lot-operation-editor/spec.md`

## Summary

The aim is to make the lot operation editor embedded on `training/receiveMaterial` a receiving-only editor:

- The operation is locked to **Receive** and shown read-only.
- **Output Lots** is visible immediately.
- **+** opens the project's `components/outputLotEventEditor`.
- New output lots default to the **RCV** serialization, the **"At"** asset as location, and the screen's **order number**.

The approach configures the two existing project copies. It adds optional params, edits existing binding transforms, swaps one popup path, and adds a save-result message. It adds no new views and no new script modules. All MES reads and writes stay on the `system.kanoa.*` calls the editors already use.

The key technical point (R1) addresses the regression risk the user raised. The editor rebuilds its working state from `params.value` on every change, so the Receive id is injected **inside that rebuild** rather than set once on the dropdown.

## Technical Context

**Language/Version**: Ignition Perspective view JSON; inline Jython 2.7 transforms and event scripts (Ignition 8.3.10)

**Primary Dependencies**: KanoaMES 1.15.11 `system.kanoa.lot`, `system.kanoa.serial`, `system.kanoa.order`, `system.kanoa.asset`, `system.kanoa.toast`

**Storage**: KanoaMES SQL Server tables, through the Kanoa APIs only. No schema change.

**Testing**: `python3 -m json.tool` on the changed views, plus the manual Gateway scenarios in [quickstart.md](./quickstart.md). No automated Perspective harness exists.

**Target Platform**: Perspective session on the local Docker Compose Gateway, project `kanoaCustomCore` (inherits `kanoaAPP`)

**Project Type**: Ignition Perspective configuration change

**Performance Goals**: Editor opens with its defaults with no noticeable delay. Each default adds at most one filtered Kanoa lookup.

**Constraints**:
- `kanoaAPP` is not touched.
- Changes are backward compatible: with the new params empty, the components behave as today.
- Tab indentation in scripts.

**Scale/Scope**: 3 view files, about 12 property or script edits; single operator per screen

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| # | Principle | Status | Evidence |
|---|-----------|--------|----------|
| I | Version-controlled Gateway state | ✅ Pass | All edits are to `view.json` files under `services/ignition/projects/kanoaCustomCore`. They are exported and committed, with no Designer-only state. |
| II | Project boundaries | ✅ Pass, with a note | `kanoaAPP` is untouched (static check in quickstart). The edited views live in `kanoaCustomCore` under `components/`, which does **not** override the vendor paths `kanoa/mes/lots/*`, so inheritance is not broken. The copies themselves predate this feature. See Complexity Tracking. |
| III | Jython 2.7 / Ignition API | ✅ Pass | Only inline transforms and event scripts in the existing style, Jython 2.7 syntax, tabs. |
| IV | API-first, idempotent | ✅ Pass | Name lookups through `getLotOperations` and `getSerialNumbers` with `enabled` filters, the same as `ops.receiving.getReceivingConfiguration`. Writes stay on `executeLotOperation`, `addLot`, and `getNextSerialNumber`. Save is disabled while a save is in flight. Failures now surface (R8) instead of the popup closing silently. |
| V | Verifiable, observable | ✅ Pass | Quickstart V1–V11 plus JSON checks. The existing toasts report failures. The view scripts use `system.perspective.print` as in the vendor code. No new mutating script module is added that would need a named logger. |
| VI | Kanoa-first, no new custom components or methods | ✅ Pass (approved 2026-12-11) | See the section below. No new component or method is created. The feature **extends two already-copied components** beyond their copied purpose, and the constitution requires renewed approval for that. |

### Kanoa-first evaluation and approval request (Principle VI)

**Requirement**: Receive Material needs a lot operation editor locked to Receive, with Output Lots visible by default, and output lots that default to the RCV serialization, the "At" location, and the order number.

**Native assets evaluated**:

| Native asset | Why it is not sufficient as is |
|--------------|-------------------------------|
| `kanoaAPP` `kanoa/mes/lots/lotOperationEditor` | Has no input to preselect or lock an operation. The operator can change or clear it. Output Lots is hidden until both an operation and an asset are chosen. Editing it is prohibited (Principle II, vendor-managed). |
| `kanoaAPP` `kanoa/mes/lots/outputLotEventEditor` | Forces serialization to empty and has no input for a default serialization or order number. Closes before the save outcome is known. Editing it is prohibited. |
| `system.kanoa.lot.executeLotOperation`, `getLotOperations`, `serial.getSerialNumbers`, `order.getProductionOrders` | Used as they are. They cover all the data operations, and no new method is needed. |
| Perspective features (params, bindings, page messages) | Used for all of the changes. |

**Proposal**:
- Keep the existing project copies `kanoaCustomCore/components/lotOperationEditor` and `components/outputLotEventEditor` as an approved, project-local deviation.
- Extend them only with the optional params and behaviours in [contracts/view-interfaces.md](./contracts/view-interfaces.md).
- With those params empty, the copies behave like the vendor views.

**Maintenance cost**: When KanoaMES is upgraded, compare the two copies with the new vendor versions. The quickstart V10 check confirms the vendor views are unaffected.

**Approval**: ☑ Approved by the project owner on 2026-12-11, in the planning conversation, for the scope described in this plan and [contracts/view-interfaces.md](./contracts/view-interfaces.md). Any extension beyond that scope requires renewed approval.

## Project Structure

### Documentation (this feature)

```text
specs/005-receive-lot-operation-editor/
├── plan.md                    # This file
├── research.md                # Phase 0: baseline analysis and decisions R1–R10
├── data-model.md              # Phase 1: MES records and view state
├── quickstart.md              # Phase 1: validation scenarios V1–V11
├── contracts/
│   └── view-interfaces.md     # Phase 1: params and page-message contract
├── checklists/requirements.md
└── tasks.md                   # Phase 2 (/speckit-tasks)
```

### Source Code (repository root)

```text
services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/
├── components/
│   ├── lotOperationEditor/view.json      # R1 lock, R2 message, R3 display and +, R4 path, R8 save result
│   └── outputLotEventEditor/view.json    # R6 RCV default, R7 order default, R8 saving and close on result
└── training/
    └── receiveMaterial/view.json         # R9 pass lotOperationName, serialName, orderNumber
```

**Structure Decision**: Three existing Perspective views in `kanoaCustomCore` are edited. No resources are added in `KANOA_SCRIPTS` or `kanoaAPP`.

## Implementation outline (per file)

1. **`lotOperationEditor/view.json`**
   1. Add params `lotOperationName` (`""`), `serialName` (`""`), and `orderNumber` (null), with `propConfig` `paramDirection: input`.
   2. `custom.lotOperationEventInfo` transform: after the fetch, if `lotOperationId` is None and `self.params.lotOperationName` is set, set it from `getLotOperations({'lotOperationName': name, 'enabled': True})` (R1).
   3. `custom.display` transform: when `lotOperationName` is set, ignore the asset condition for visibility (R3).
   4. `ddLotOperation`: `props.enabled` → `not lotOperationName and (canCreate or canUpdate)`. Set `showClearIcon` to off when locked. Bind the placeholder to "Receive operation is not configured" when locked and unresolved (R1, R2).
   5. Output Lots `btnAddLotEvent`:
      - Set `enabled` to require `assetId`, and add the tooltip.
      - Change the popup path to `components/outputLotEventEditor`.
      - Add `serialName` and `workOrderName` to the params (R3, R4, R6, R7).
   6. Output Lots `btnEditLotEvent`: change the popup path (R4).
   7. `root.saveLotOperation()`: return `(ok, msg)`. In the `sendOutputLotEvent` handler, send `outputLotEventSaved {ok, message}` on every outcome, including an `addLot` failure (R8).
2. **`outputLotEventEditor/view.json`**
   1. `custom.lotEventInfo` transform, for new lots: default `workOrderName` from `params.value.workOrderName`. When an RCV serial exists for `params.value.serialName`, set the preview `lotName` (R6, R7).
   2. `ddSerialization.props.value`: a property binding on `view.params.value` that returns the RCV `serialId` for new lots, else None (R6).
   3. Add `custom.saving`. `btnSave` sets `saving = True`, sends the message, and does not close the popup. Its `enabled` is bound to `not saving` (R8).
   4. Add a root message handler `outputLotEventSaved`: on `ok`, close popup `outputLotEditor`; otherwise set `saving = False` (R8).
3. **`receiveMaterial/view.json`**: on the embedded view, add `props.params` (`value` nulls, `lotOperationName: "Receive"`, `serialName: "RCV"`) and a `propConfig` binding of `props.params.orderNumber` to `view.custom.order.orderNumber` (R9).

## Risks

| Risk | Mitigation | Check |
|------|------------|-------|
| Locking the operation breaks the add flow (raised by the user) | The id is injected in the rebuild transform. The dropdown binding and all dependants stay unchanged (R1). | V2, V3, V7 |
| Two bindings on `params.value` race and the lot name preview is lost | The `lotEventInfo` transform writes the same preview (R6). The real name comes from the consumed serial at save. | V2 |
| The parent re-pushes params and clears `lotOperationEventId` | The parent's `value` is static. `orderNumber` is a separate key (R9). | V7 |
| The project copy differs from the vendor editor in the save handshake | Both use `sendOutputLotEvent`. The new reply is additive. | V3, V6 |

## Complexity Tracking

| Violation / deviation | Why needed | Simpler alternative rejected because |
|-----------------------|------------|-------------------------------------|
| Extending the project copies of two vendor lot editors (Principle VI renewed approval; Principle II duplication of inherited resources) | The vendor views cannot preselect or lock an operation, default serialization or order, or keep the popup open on failure, and they must not be edited. | Using the vendor views unchanged fails FR-001–FR-011. Rebuilding the editors from scratch would be a larger fork. The copies already exist, and this keeps the change to optional params. |

## Kanoa upgrade note

After any KanoaMES upgrade, compare `kanoaCustomCore` `components/lotOperationEditor` and `components/outputLotEventEditor` with `kanoaAPP` `kanoa/mes/lots/lotOperationEditor` and `kanoa/mes/lots/outputLotEventEditor`. Carry vendor fixes into the copies, keeping the feature-005 changes listed in [contracts/view-interfaces.md](./contracts/view-interfaces.md). Then re-run quickstart V1–V11.
