# Implementation Plan: Show Previously Received Lots for the Order

**Branch**: `007-show-order-received-lots` (spec folder; work is currently on `main`) | **Date**: 2026-12-11 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `/specs/007-show-order-received-lots/spec.md`

## Summary

On Receive Material, the Output Lots table of the embedded `components/lotOperationEditor` (LOE) must list **every lot already received for the order**. The operator must be able to add new lots and edit or delete any of them, across visits.

Kanoa stores each editor save as a separate lot operation event (research R1). The design therefore:
1. **Loads** the order's lots with the native `getLotEvents({'workOrderId', 'lotOperationName', 'itemSourceName'})` and merges in the current event's rows (R2).
2. **Saves** new lots and edits to current-event lots exactly as today, but sends `executeLotOperation` only the current-event rows, so earlier lots are never moved or duplicated (R3).
3. **Edits** earlier lots in place with the native `updateLotEvent`. Delete already uses the native `deleteLotEvent` (R4).

A new optional LOE param `workOrderId` turns this on. `receiveMaterial` binds it. With the param empty, the LOE behaves exactly as now.

## Technical Context

**Language/Version**: Ignition Perspective view JSON with inline Jython 2.7 transforms, handlers and custom methods (Ignition 8.3.10)

**Primary Dependencies**: KanoaMES 1.15.11 `system.kanoa.lot.getLotEvents`, `executeLotOperation`, `updateLotEvent`, `deleteLotEvent`; `system.kanoa.order.getProductionOrders`; `system.kanoa.toast`

**Storage**: KanoaMES SQL Server through the APIs only. No schema change.

**Testing**: static JSON checks, a Jython 2.7.4 compile with the Gateway jar, and Gateway scenarios V1–V10 with database before/after snapshots ([quickstart.md](./quickstart.md))

**Target Platform**: Perspective session, project `kanoaCustomCore`

**Project Type**: Ignition Perspective configuration change

**Performance Goals**: The table is filled in under 2 seconds (SC-002). There are 2 filtered `getLotEvents` calls per refresh.

**Constraints**:
- `kanoaAPP` is not touched.
- Backward compatible when `workOrderId` is null.
- The vendor-derived save handshake from feature 005 must keep working.

**Scale/Scope**: 2 views (LOE: about 5 edits; RM: 1 binding). Tens of lots per order.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| # | Principle | Status | Evidence |
|---|-----------|--------|----------|
| I | Version-controlled state | ✅ Pass | Only exported `view.json` files are changed. |
| II | Project boundaries | ✅ Pass | `kanoaAPP` is untouched (S3). The edits are in the `kanoaCustomCore` project copies. |
| III | Jython 2.7 | ✅ Pass | Inline scripts in the existing style, compiled with the Gateway's Jython 2.7.4 (S2). |
| IV | API-first, idempotent | ✅ Pass | Only documented `system.kanoa.lot.*` calls, no SQL. Each lot event is updated or deleted by its id. New lots keep today's path. Failures produce a toast and `ok: False`, and the popup stays open. |
| V | Verifiable | ✅ Pass | V1–V10 with database before/after evidence. The edit, delete and add paths are verified against unchanged neighbour rows. |
| VI | Kanoa-first | ✅ Pass (approved 2026-12-11) | No new component or method. Every capability is native (research R7). However, the **approved copy of `components/lotOperationEditor` is extended beyond the scope approved on 2026-12-11** (feature 005), and the constitution requires renewed approval for that. See below. |

### Principle VI: renewed approval request

**Requirement**: List, edit and delete every lot of the order in the Receive Material Output Lots table, across visits (spec FR-001–FR-009).

**Native assets evaluated**: see [research.md R7](./research.md).
- Kanoa provides every data operation: `getLotEvents` with a `workOrderId` filter, `updateLotEvent`, `deleteLotEvent` and `executeLotOperation`.
- The vendor `kanoa/mes/lots/lotOperationEditor` only lists one event's lots, and it must not be edited.

**Proposed extension of the existing approved copy** (`kanoaCustomCore/components/lotOperationEditor`), exactly as in [contracts/view-interfaces.md](./contracts/view-interfaces.md):
1. A new optional param `workOrderId`.
2. The `custom.outputLotEvents.data` transform: the order's rows ∪ the current-event rows, newest first.
3. `saveLotOperation`: filter the output list to the current event plus new rows.
4. The `sendOutputLotEvent` handler: route edits of earlier rows to `updateLotEvent`.
5. `btnEditLotEvent`: pass the row's own `lotOperationEventId`.
6. In `training/receiveMaterial`, bind `workOrderId`.

No new view, script module or library function is added. `components/outputLotEventEditor` is not changed.

**Maintenance cost**: three more script blocks in the project copy to compare at each KanoaMES upgrade. The most sensitive one is the save filter, because it depends on the documented `executeLotOperation` semantics; quickstart V4–V6 recheck it.

**Approval**: ☑ Approved by the project owner on 2026-12-11, in the planning conversation, for the scope described in this plan and [contracts/view-interfaces.md](./contracts/view-interfaces.md). Any extension beyond that scope requires renewed approval.

Post-design re-check: all pass. VI is approved, as recorded above.

## Project Structure

### Documentation (this feature)

```text
specs/007-show-order-received-lots/
├── spec.md, plan.md, research.md (R1–R7), data-model.md, quickstart.md (S1–S4, V1–V10)
├── contracts/view-interfaces.md
└── checklists/requirements.md
```

### Source Code (repository root)

```text
services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/
├── components/lotOperationEditor/view.json    # C1, C2
└── training/receiveMaterial/view.json         # C3: props.params.workOrderId binding
```

**Structure Decision**: Only the two views are changed. `components/outputLotEventEditor` and all `kanoaAPP` resources are left alone.

## Implementation outline (LOE, in order)

1. **Param**: add `params.workOrderId = null` with `propConfig` `paramDirection: input`.
2. **Load**:
   - Add `"workOrderId": "{view.params.workOrderId}"` to the `outputLotEvents.data` expr-struct.
   - In the transform, if `workOrderId` is set, load the order's rows with `getLotEvents` (workOrderId, `self.params.lotOperationName` or `'Receive'`, `output`) and the current-event rows, merge them by `lotEventId`, and sort by `tStamp` descending.
   - Otherwise keep today's single call.
3. **Save filter**: in `saveLotOperation`, when `self.view.params.workOrderId` is set, `outputs = [r for r in data if r['lotEventId'] is None or r['lotOperationEventId'] == currentEventId]`.
   - `currentEventId` is `lotOperationEventInfo['lotOperationEventId']`. When it is None, only new rows are sent, and a new event is created.
4. **Edit routing**:
   - `btnEditLotEvent` passes the selected row's `lotOperationEventId`.
   - In `sendOutputLotEvent`, for an existing `lotEventId` whose table row's `lotOperationEventId` differs from the current event, build the `updateLotEvent` dict (required keys per research R4, from the payload with the row as a fallback), call it, show a toast, refresh `outputLotEvents.data`, send `lotUpdate`, and reply `outputLotEventSaved`.
   - All other cases follow today's path.
5. **RM**: bind `props.params.workOrderId` ← `view.custom.order.workOrderId`.
6. Use the round-trip serializer for every JSON write, take a baseline and a structural diff, and run a Jython compile.

## Risks

- **`executeLotOperation` semantics for a filtered list**: if Kanoa treated rows missing from the list as deletions, current-event rows would be affected. The filter always includes every current-event row, so no current-event row is ever missing. V4 checks the database.
- **OLE payload keys for `updateLotEvent`**: verified during implementation, with the table row as a fallback (research R4).
- **Concurrent operators on the same order**: last write wins, the same as Kanoa today. Out of scope.
- **Regression of the feature 005 add flow** (the user's earlier warning about the dropdown): the add path and the Receive lock are untouched. V9 checks them.

## Complexity Tracking

| Violation | Why needed | Simpler alternative rejected because |
|-----------|-----------|--------------------------------------|
| Extending the approved LOE copy (Principle VI, renewed approval) | The vendor editor is limited to one event and must not be edited | Showing earlier lots read-only (option A) was rejected by the user, who chose B. Loading each earlier event into the editor would change "At" and time per lot, which confuses the operator. |
