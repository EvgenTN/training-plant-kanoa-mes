---

description: "Task list for Receive Lot Operation Editor"
---

# Tasks: Receive Lot Operation Editor

**Input**: Design documents from `/specs/005-receive-lot-operation-editor/`

**Prerequisites**: [plan.md](./plan.md), [spec.md](./spec.md), [research.md](./research.md), [data-model.md](./data-model.md), [contracts/view-interfaces.md](./contracts/view-interfaces.md), [quickstart.md](./quickstart.md)

**Tests**: The spec requests no automated tests, and no Perspective test harness exists. Verification is the JSON check plus the manual Gateway scenarios V1–V11 in [quickstart.md](./quickstart.md), as Constitution Principle V requires. Each story phase ends with its validation task.

**Organization**: Tasks are grouped by user story so that each story can be implemented and tested on its own.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies on incomplete tasks)
- **[Story]**: The user story the task belongs to (US1, US2, US3)

## Path Conventions

All views are under `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/`:

- **LOE** = `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/components/lotOperationEditor/view.json`
- **OLE** = `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/components/outputLotEventEditor/view.json`
- **RM** = `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/training/receiveMaterial/view.json`

**Editing rules for every task:**
- Edit the JSON programmatically, for example with a small Python script that loads, changes, and dumps it, keeping key order, 2-space indent, and `ensure_ascii=False`. Alternatively, edit precisely by hand.
- Inline Jython script code uses **tab** indentation and Jython 2.7 syntax (Constitution III).
- Find components by `meta.name`. LOE contains two components named `btnAddLotEvent` and `btnEditLotEvent`: one under `flxInputLots` and one under `flxOutputLots`. **Only change the ones under `flxOutputLots`** unless a task says otherwise.
- Do not touch anything under `services/ignition/projects/kanoaAPP` (Constitution II).

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Confirm the baseline and the prerequisites before any edit

- [X] T001 Record the baseline. Run `python3 -m json.tool` on LOE, OLE, and RM and confirm each parses. Save `git diff --stat` for the three files to `specs/005-receive-lot-operation-editor/evidence/baseline.txt` so later diffs contain only this feature's changes. RM already has uncommitted edits in the working tree; note this in the file.
- [X] T002 [P] Confirm the master data from the quickstart prerequisites on the local Gateway, either through the Kanoa configuration screens or a Script Console call to `system.kanoa.lot.getLotOperations({'lotOperationName': 'Receive', 'enabled': True})` and `system.kanoa.serial.getSerialNumbers({'serialName': 'RCV', 'enabled': True})`. Check four things: Receive exists, it has `allowOutputLots = true`, it has at least one asset link, and RCV exists. Record the results in `specs/005-receive-lot-operation-editor/evidence/prerequisites.md`.

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Add the new params and the call-site wiring that every story reads ([contracts/view-interfaces.md](./contracts/view-interfaces.md) §1)

**⚠️ CRITICAL**: No user story work can begin until this phase is complete

- [X] T003 [P] In LOE, add three top-level input params next to the existing `params.value`:
  - `"lotOperationName": ""`
  - `"serialName": ""`
  - `"orderNumber": null`

  For each one, add a `propConfig` entry `"params.<name>": {"paramDirection": "input", "persistent": true}`. Leave the existing `params.value` default `{lotId, lotOperationEventId, lotOperationId}` unchanged.
- [X] T004 [P] In RM, on the embedded view `root.children[7]` (`meta.name` `EmbeddedView`, `props.path` `components/lotOperationEditor`), set `props.params` to:
  - `{"value": {"lotId": null, "lotOperationEventId": null, "lotOperationId": null}, "lotOperationName": "Receive", "serialName": "RCV", "orderNumber": null}`

  Add `propConfig` `"props.params.orderNumber"` as a property binding on `view.custom.order.orderNumber` with no transform. This is the raw value, **not** `lblOrderNumberValue.props.text`, so the "—" placeholder is never passed. Keep `value` static (research R9).

**Checkpoint**: The views load, and the editor behaves as before, because the new params are not read yet.

---

## Phase 3: User Story 1 - Lot operation is fixed to Receive (Priority: P1) 🎯 MVP

**Goal**: The embedded editor opens with Receive selected, which cannot be changed or cleared. A clear message appears if Receive is not configured.

**Independent Test**: Open Receive Material for an eligible order. The operation shows "Receive", is disabled, and has no clear icon. After disabling or renaming Receive, the placeholder says it is not configured (quickstart V1 operation part, V9).

### Implementation for User Story 1

- [X] T005 [US1] In LOE, extend the transform of `propConfig["custom.lotOperationEventInfo"]`, keeping the existing fetch. After `info = system.kanoa.utilities.convertDatasetRowToJSON(system.kanoa.lot.getLotsForLotOperationEvent({...}),0)`:
  - Add: `lotOperationName = self.params.lotOperationName`.
  - If `lotOperationName` is set and `info['lotOperationId'] is None`, set `info['lotOperationId'] = system.kanoa.utilities.getFieldValue('lotOperationId', system.kanoa.lot.getLotOperations({'lotOperationName': lotOperationName, 'enabled': True}))`.
  - Return `info`.

  Do **not** change the binding source (`view.params.value`). The id must be re-applied on every rebuild of `lotOperationEventInfo` (research R1; FR-001, FR-017).
- [X] T006 [US1] In LOE, on component `ddLotOperation`:
  - Change the `props.enabled` binding to an expr-struct over `{view.custom.userAction}` and `{view.params.lotOperationName}`, returning `not lotOperationName and (userAction['canCreate'] or userAction['canUpdate'])`.
  - Add a `props.showClearIcon` expression binding: `len({view.params.lotOperationName}) = 0`.
  - Add a `props.placeholder.text` expr-struct binding over `{view.params.lotOperationName}` and `{view.custom.lotOperationEventInfo.lotOperationId}`. It returns `'%s operation is not configured' % name` when a name is set and the id is None, and `'Add Operation...'` otherwise.
  - Keep the bidirectional `props.value` binding and the `props.options` binding unchanged (research R1, R2; FR-002, FR-003).
- [ ] T007 [US1] Validate on the local Gateway: check the JSON parses with `python3 -m json.tool`, trigger a project scan, and run quickstart V1 (operation checks only) and V9. Record the results in `specs/005-receive-lot-operation-editor/evidence/us1.md`.

**Checkpoint**: The operation is locked to Receive. The existing manual flow, where the operator picks "At" and the section appears, still works.

---

## Phase 4: User Story 2 - Add an output lot from the Receive Material screen (Priority: P1)

**Goal**: Output Lots is visible immediately. + is enabled once an "At" asset is chosen and opens the project's output lot editor. Saving adds the lot. A failed save keeps the editor open, and repeated clicks don't duplicate.

**Independent Test**:
- Open Receive Material: the Output Lots table is visible and + is disabled with a hint.
- Pick an asset in "At", select +, choose an item, and save: one new row appears.
- A forced failure keeps the popup open (quickstart V1 table part, V2 open, V3, V6, V7, V10, V11).

### Implementation for User Story 2

- [X] T008 [US2] In LOE, change the transform of `propConfig["custom.display"]`. When `self.params.lotOperationName` is set, skip the `assetId is None` early return; the `lotOperationId is None` check still applies. Return the matching operation row's `allowInputLots` and `allowOutputLots`. Without `lotOperationName`, keep the current logic exactly (research R3; FR-004, FR-016).
- [X] T009 [US2] In LOE, on `flxOutputLots` → `btnAddLotEvent`:
  - Bind `props.enabled` with an expr-struct over `{view.custom.outputLotEvents.userAction}` and `{view.custom.lotOperationEventInfo.assetId}`, returning `userAction['canCreate'] and assetId is not None`. If an existing enabled or display binding uses `canCreate`, keep its intent.
  - Bind `meta.tooltip.enabled` and `meta.tooltip.text` to show "Select a location in 'At' first" while `assetId` is None.
  - In its `onActionPerformed` script, change only the `openPopup` view path from `'kanoa/mes/lots/outputLotEventEditor'` to `'components/outputLotEventEditor'`. Keep the popup id `'outputLotEditor'`, the title, and the existing params dict (research R3, R4; FR-005, FR-010).
- [X] T010 [US2] In LOE, on `flxOutputLots` → `btnEditLotEvent` `onActionPerformed`, change the `openPopup` view path from `'kanoa/mes/lots/outputLotEventEditor'` to `'components/outputLotEventEditor'`. Leave the input-lot buttons under `flxInputLots` on the vendor `inputLotEventEditor` (research R4).
- [X] T011 [US2] In LOE, `root.scripts.customMethods` `saveLotOperation`:
  - Make it `return (msg is None or msg == '', msg)` after the existing refreshes and toast.
  - In the root message handler `sendOutputLotEvent`:
    - On the `addLot` failure branch, after the existing error toast, call `system.perspective.sendMessage('outputLotEventSaved', {'ok': False, 'message': msg}, scope='page')` before `return`.
    - Replace the final `self.saveLotOperation()` with `ok, msg = self.saveLotOperation()`, followed by `system.perspective.sendMessage('outputLotEventSaved', {'ok': ok, 'message': msg or ''}, scope='page')`.

  Keep all existing toasts (research R8; FR-007, FR-008).
- [X] T012 [P] [US2] In OLE (can run in parallel with T008–T011, which change a different file):
  - Add `custom.saving: false`, with `propConfig` `{"persistent": true}`.
  - `btnSave` `onActionPerformed` becomes: `self.view.custom.saving = True`, then the existing `system.perspective.sendMessage('sendOutputLotEvent', {...})`. **Remove** `system.perspective.closePopup('')`.
  - Add a `btnSave` `props.enabled` expression binding: `!{view.custom.saving}`.
  - Add a root message handler `outputLotEventSaved` (`pageScope: true`, `sessionScope: false`, `viewScope: false`). Its script: `if payload['ok']: system.perspective.closePopup('outputLotEditor')`; `else: self.view.custom.saving = False`.

  Do not change `btnClose` (research R8; FR-008; contract §3).
- [ ] T013 [US2] Validate on the local Gateway: check the JSON parses for LOE and OLE, trigger a project scan, and run quickstart V1 (Output Lots visible, + disabled with a hint), V2 (the project editor opens), V3, V6, V7, V10, and V11. Record the results in `specs/005-receive-lot-operation-editor/evidence/us2.md`. If V3 or V7 fails, check the T005 injection first, because it is the risk the user flagged.

**Checkpoint**: Receiving lots can be added end to end from Receive Material. This is the MVP: US1 + US2.

---

## Phase 5: User Story 3 - Output lot editor opens with receiving defaults (Priority: P2)

**Goal**: A new lot opens with serialization RCV (if it exists) and its preview lot name, location = the "At" asset, and Order # = the screen's order number. All other defaults stay as they are today.

**Independent Test**:
- With RCV enabled, select +. Serialization is RCV with a preview name, location is the "At" asset, and Order # matches the label.
- With RCV disabled, serialization is empty and no error appears.
- Closing without saving does not advance the counter (quickstart V2 defaults, V4, V5, V8).

### Implementation for User Story 3

- [X] T014 [US3] In LOE, on `flxOutputLots` → `btnAddLotEvent` `onActionPerformed`, add two keys to the `params['value']` dict passed to `openPopup`:
  - `'serialName': self.view.params.serialName`
  - `'workOrderName': self.view.params.orderNumber`

  Keep the existing keys `lotEventId`, `lotOperationEventId`, `lotId`, `lotOperationId`, and `assetId`. The location default already flows through `assetId` (research R5, R6, R7; contract §2; FR-010, FR-011).
- [X] T015 [P] [US3] In OLE, extend the `propConfig["custom.lotEventInfo"]` transform inside the existing `if lotEventInfo['lotEventId'] is None:` block, after the asset defaults:
  - Read `p = self.params.value`.
  - **Order number**: `workOrderName = p.get('workOrderName') if hasattr(p, 'get') else None`. If `workOrderName` is set and not blank, and `not lotEventInfo['workOrderName']`, set `lotEventInfo['workOrderName'] = unicode(workOrderName)`.
  - **Serial preview**: read `serialName` the same way. If it is set, look up `si = system.kanoa.utilities.convertDatasetRowToJSON(system.kanoa.serial.getSerialNumbers({'serialName': serialName, 'enabled': True}), 0)`. If `si['serialId'] is not None`, set `lotEventInfo['lotName'] = "%s%s%s" % (si['prefix'] or '', str((si['serialValue'] or 0) + 1).zfill(si['zfill'] or 0), si['suffix'] or '')`.
  - Defaults apply only to new lots. An empty or None value leaves the field as today (research R6, R7; FR-009, FR-011, FR-012).
- [X] T016 [US3] In OLE, on component `ddSerialization`, replace the `props.value` binding: the `expr` `now(0)` that returns `None` becomes a **property** binding on `view.params.value` (`overlayOptOut: true`). Its transform:
  - If `value['lotEventId']` is set, or `serialName` is empty, return `None`.
  - Otherwise return `system.kanoa.utilities.getFieldValue('serialId', system.kanoa.serial.getSerialNumbers({'serialName': serialName, 'enabled': True}))`, which is None when RCV is missing, with no error.

  Read `serialName` with `value.get('serialName')` if the key exists. Keep the existing `onChange` script unchanged; it loads `serialInfo` and writes the preview name. Keep `props.options` unchanged (research R6; FR-009, FR-013).
- [ ] T017 [US3] Validate on the local Gateway: check the JSON parses for LOE and OLE, trigger a project scan, and run quickstart V2 (all defaults), V4, V5, and V8. Re-run V3 to confirm the saved lot is linked to the work order and named from RCV. Record the results in `specs/005-receive-lot-operation-editor/evidence/us3.md`.

**Checkpoint**: All three stories work. Defaults stay editable, and the vendor views are unchanged.

---

## Phase 6: Polish & Cross-Cutting Concerns

- [X] T018 Run the quickstart static checks: JSON parse for LOE, OLE, and RM, and an empty `git diff --stat -- services/ignition/projects/kanoaAPP`. Review `git diff` for the three views against `evidence/baseline.txt` to confirm nothing changed beyond tasks T003–T016. Look especially for unrelated Designer re-exports of `resource.json` or `thumbnail.png` (Constitution workflow step 4).
- [ ] T019 Run the full quickstart V1–V11 once more on a fresh session as a regression pass. Write the consolidated results, with the order number and lot names used, to `specs/005-receive-lot-operation-editor/evidence/quickstart-results.md`. Use that file to fill the pull request Testing section (Constitution V).
- [ ] T020 [P] Note the approved Principle VI deviation in the pull request description and point to the plan section "Kanoa-first evaluation and approval request". Add a "Kanoa upgrade" note in `specs/005-receive-lot-operation-editor/plan.md`: compare LOE and OLE with `kanoaAPP` `kanoa/mes/lots/lotOperationEditor` and `outputLotEventEditor` after a KanoaMES upgrade.

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: none. T002 can run in parallel with T001.
- **Foundational (Phase 2)**: after Setup. T003 (LOE) and T004 (RM) are different files and can run in parallel. **Blocks all stories.**
- **US1 (Phase 3)**: after Phase 2.
- **US2 (Phase 4)**: after Phase 2. Its validation (T013) needs US1's T005, because + uses the injected operation id. US2 is therefore delivered after US1.
- **US3 (Phase 5)**: after Phase 2. T014 edits the same script as T009, so do T014 after T009. Its validation needs US2's + path.
- **Polish (Phase 6)**: after the desired stories.

### Same-file sequencing (no [P] between these)

- **LOE**: T003 → T005 → T006 → T008 → T009 → T010 → T011 → T014
- **OLE**: T012 → T015 → T016
- **RM**: T004

### Parallel Opportunities

- T001 ‖ T002
- T003 ‖ T004
- T012 (OLE) ‖ T008–T011 (LOE)
- T015 (OLE) ‖ T014 (LOE)
- T020 ‖ T018/T019

## Parallel Example: User Story 2

```bash
# LOE and OLE are different files:
Task: "T008–T011 lotOperationEditor display, + path, edit path, save result in components/lotOperationEditor/view.json"
Task: "T012 outputLotEventEditor saving flag and outputLotEventSaved handler in components/outputLotEventEditor/view.json"
```

## Parallel Example: User Story 3

```bash
Task: "T014 pass serialName/workOrderName from + in components/lotOperationEditor/view.json"
Task: "T015 new-lot defaults in custom.lotEventInfo transform in components/outputLotEventEditor/view.json"
```

---

## Implementation Strategy

### MVP First (US1 + US2)

1. Phase 1 → Phase 2.
2. US1 (T005–T007): stop and validate that the lock does not break the manual flow.
3. US2 (T008–T013): stop and validate the add flow end to end. This is the shippable MVP.

### Incremental Delivery

1. Setup + Foundational. The behaviour is unchanged at this point, which makes it a safe checkpoint.
2. + US1, validated with V1 and V9.
3. + US2, validated with V2, V3, V6, V7, V10, V11. This completes the MVP.
4. + US3, validated with V2 defaults, V4, V5, V8.
5. Polish: full regression and evidence.

---

## Implementation notes (2026-12-11)

- **T011 deviation (approved scope, FR-008)**: The original `saveLotOperation` wrote the returned event id into `params.value.lotOperationEventId` even when `executeLotOperation` failed. That would reset the existing event and the "At" asset on a failed second lot. The failure path now returns early: it keeps the event, refreshes only the lot tables to drop the unsaved row, and returns `(False, msg)`. A failure of `getNextSerialNumber` is also reported back instead of being overwritten by the `addLot` result.
- **Known limitation (unchanged from vendor)**: if `addLot` succeeds but `executeLotOperation` then fails, the lot already exists without an event, and that serial number is used.
- **Prerequisites**: Receive has no asset links. "At" therefore lists all assets the user can access (see `evidence/prerequisites.md`).
- **Open**: T007, T013, T017, T019 need a Perspective session on the Gateway after a project scan. These were not run by the implementing agent (no Gateway API token or browser available). T020 needs the pull request description.

## Notes

- Total: 20 tasks. Setup 2, Foundational 2, US1 3, US2 6, US3 4, Polish 3.
- Every new param is optional. With it empty, LOE and OLE must behave exactly like the vendor copies (FR-016).
- Commit after each phase checkpoint. Stop at any checkpoint to validate.
