---

description: "Task list template for feature implementation"
---

# Tasks: Prefill Output Lot Item From Order

**Input**: Design documents from `/specs/010-prefill-order-item/`

**Prerequisites**: [plan.md](./plan.md) (required), [spec.md](./spec.md) (required for user stories), [research.md](./research.md), [data-model.md](./data-model.md), [contracts/](./contracts/)

**Tests**: No automated test tasks are included: tests were not explicitly requested. Manual Gateway validation is covered by the story phases and by [quickstart.md](./quickstart.md).

**Organization**: Tasks are grouped by user story to enable independent implementation and testing of each story.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: Can run in parallel (different files, no dependencies)
- **[Story]**: Which user story this task belongs to (e.g., US1, US2)
- Include exact file paths in descriptions

## Path Conventions

- All source paths are project-relative from the repository root: `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/`
- Documentation paths are relative to `specs/010-prefill-order-item/`

---

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Confirm the three target views are valid and that no unrelated work is in progress.

- [X] T001 [P] Validate baseline JSON of `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/training/receiveMaterial/view.json` with `python3 -m json.tool`
- [X] T002 [P] Validate baseline JSON of `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/components/lotOperationEditor/view.json` with `python3 -m json.tool`
- [X] T003 [P] Validate baseline JSON of `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/components/outputLotEventEditor/view.json` with `python3 -m json.tool`

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Governance and baseline checks that MUST be complete before ANY user story work.

**⚠️ CRITICAL**: No user story work can begin until this phase is complete.

- [X] T004 Confirm the renewed Principle VI approval for extending the receiving view copies is recorded in `specs/010-prefill-order-item/plan.md`, and carry that reference into the pull request description before editing any view
- [X] T005 Confirm `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/training/receiveMaterial/view.json`, `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/components/lotOperationEditor/view.json`, `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/components/outputLotEventEditor/view.json` and their sibling `resource.json` files contain no unrelated uncommitted changes

**Checkpoint**: Foundation ready - user story implementation can now begin.

---

## Phase 3: User Story 1 - Output lot editor opens with the order's item (Priority: P1) 🎯 MVP

**Goal**: A lot started with **+** from Receive Material has the opened order's item already selected and visible in the Item field.

**Independent Test**: Open Receive Material for Rcv01, select **+** in Output Lots, and verify quickstart V1 and V2 in `specs/010-prefill-order-item/quickstart.md`: the Item label and tree show the order's item with no operator action, and saving unchanged records that item.

### Implementation for User Story 1

- [X] T006 [P] [US1] Add `props.params.itemId` to the embedded `components/lotOperationEditor` in `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/training/receiveMaterial/view.json`, bound from `view.custom.order.itemId` using the same `propConfig` binding pattern as `props.params.orderNumber`
- [X] T007 [P] [US1] Declare nullable input param `itemId` with default `null` in `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/components/lotOperationEditor/view.json`, alongside the existing `orderNumber`, `serialName` and `workOrderId` params
- [X] T008 [US1] Add `itemId: self.view.params.itemId` to the `params.value` dict built by `btnAddLotEvent-1` in `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/components/lotOperationEditor/view.json` (depends on T007)
- [X] T009 [US1] In `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/components/outputLotEventEditor/view.json`, extend the existing `custom.lotEventInfo` binding inside `if lotEventInfo['lotEventId'] is None:` to read optional `params.value.itemId`; when set, resolve an enabled row with `system.kanoa.item.getItems({'itemId': <id>, 'enabled': True})` and `system.kanoa.utilities.convertDatasetRowToJSON(..., 0)`, and set `lotEventInfo.itemId`/`lotEventInfo.itemPath` from that row only when it exists and its `itemPath` is allowed by `custom.lotItemLinks` when that list is non-empty (depends on T006 and T008)
- [X] T010 [US1] Bind `evTreeSelector.props.params.values.path` to `view.custom.lotEventInfo.itemPath` in `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/components/outputLotEventEditor/view.json`, leaving the selector data binding and `values.msgHandler` unchanged (depends on T009)
- [X] T011 [P] [US1] Update `attributes.lastModificationSignature` and `attributes.lastModification` in `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/training/receiveMaterial/resource.json` to match the exported view, keeping `scope`, `version`, `overridable` and `files` unchanged
- [X] T012 [P] [US1] Update `attributes.lastModificationSignature` and `attributes.lastModification` in `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/components/lotOperationEditor/resource.json` to match the exported view, keeping `scope`, `version`, `overridable` and `files` unchanged
- [X] T013 [P] [US1] Update `attributes.lastModificationSignature` and `attributes.lastModification` in `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/components/outputLotEventEditor/resource.json` to match the exported view, keeping `scope`, `version`, `overridable` and `files` unchanged
- [X] T014 [US1] Validate the changed JSON of `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/training/receiveMaterial/view.json`, `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/components/lotOperationEditor/view.json` and `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/components/outputLotEventEditor/view.json` with `python3 -m json.tool`

**Checkpoint**: User Story 1 is fully functional and independently testable via quickstart V1–V4. Stop here for the MVP validation.

---

## Phase 4: User Story 2 - Existing receiving defaults and add flow stay intact (Priority: P2)

**Goal**: The new Item default does not disturb serialization, location, order number, unit, save, edit or any other screen.

**Independent Test**: After US1, run quickstart V7–V9 in `specs/010-prefill-order-item/quickstart.md`: editing an existing lot still shows its stored item, and the other receiving defaults are identical to before.

### Implementation for User Story 2

- [X] T015 [P] [US2] Confirm `btnEditLotEvent-1` in `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/components/lotOperationEditor/view.json` still passes only `lotEventId`, `lotOperationEventId`, `lotId: None` and `lotOperationId` to the popup, with no `itemId`
- [X] T016 [P] [US2] Confirm the new item default in `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/components/outputLotEventEditor/view.json` sits inside the existing `lotEventInfo['lotEventId'] is None` guard, together with the unchanged `workOrderName` and `serialName` defaults
- [X] T017 [US2] Confirm the new default block in `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/components/outputLotEventEditor/view.json` assigns only `lotEventInfo.itemId` and `lotEventInfo.itemPath`, leaving `itemUnitId`, `serialName`, `workOrderName`, `assetId` and all validation/save handlers untouched (depends on T016)
- [ ] T018 [US2] Run quickstart V1–V10 from `specs/010-prefill-order-item/quickstart.md` against the local Gateway with order Rcv01 and record the observed results in the pull request Testing section (deferred by user request; see `verification-notes.md`)

**Checkpoint**: User Stories 1 and 2 both work independently; the receiving flow has no regression.

---

## Phase 5: Polish & Cross-Cutting Concerns

**Purpose**: Final diff, documentation and repository hygiene.

- [X] T019 [P] Review the final diff under `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/` and confirm only the three `view.json` files and three sibling `resource.json` files changed, with no `kanoaAPP` changes
- [ ] T020 [P] Add the verification evidence and the Kanoa upgrade note from `specs/010-prefill-order-item/plan.md` and `specs/010-prefill-order-item/quickstart.md` to the pull request description (evidence prepared in `specs/010-prefill-order-item/verification-notes.md`; PR not yet created)
- [X] T021 Run `git diff --check` and repeat `python3 -m json.tool` for all changed `view.json` files listed in `specs/010-prefill-order-item/quickstart.md`

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies - can start immediately
- **Foundational (Phase 2)**: Depends on Setup completion - BLOCKS all user stories
- **User Stories (Phase 3+)**: All depend on Foundational phase completion
  - US1 is the MVP increment
  - US2 validates that US1 did not regress the existing receiving flow; its final check depends on US1
- **Polish (Phase 5)**: Depends on all desired user stories being complete

### User Story Dependencies

- **User Story 1 (P1)**: Can start after Foundational (Phase 2). No dependencies on other stories.
- **User Story 2 (P2)**: Can start after Foundational (Phase 2) for static guard checks, but the Gateway validation in T018 depends on US1 being implemented.

### Within Each User Story

- US1: declare/receive the param (T006, T007) → forward it in the **+** popup (T008) → consume it in the editor binding and selector (T009, T010) → update export metadata (T011–T013) → validate JSON (T014)
- US2: confirm edit path and guard placement (T015, T016) → confirm untouched fields (T017) → Gateway validation (T018)
- No test-first tasks: tests were not requested; manual validation is described in the quickstart

### Parallel Opportunities

- T001, T002 and T003 can run in parallel (three different view files)
- T006 and T007 can run in parallel (receiveMaterial view vs lotOperationEditor view)
- T011, T012 and T013 can run in parallel after the corresponding view edits (three different `resource.json` files)
- T015 and T016 can run in parallel (two different view files)
- T019 and T020 can run in parallel (diff review vs PR documentation)

---

## Parallel Example: User Story 1

```bash
# Launch the independent param declarations together:
Task: "Add itemId to embedded lotOperationEditor in training/receiveMaterial/view.json"
Task: "Declare itemId input param in components/lotOperationEditor/view.json"

# After the view edits, launch the export metadata updates together:
Task: "Update training/receiveMaterial/resource.json"
Task: "Update components/lotOperationEditor/resource.json"
Task: "Update components/outputLotEventEditor/resource.json"
```

## Parallel Example: User Story 2

```bash
# Launch the independent static guard checks together:
Task: "Confirm edit button popup params are unchanged in components/lotOperationEditor/view.json"
Task: "Confirm the item default is inside the new-lot guard in components/outputLotEventEditor/view.json"
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup
2. Complete Phase 2: Foundational (CRITICAL - blocks all stories)
3. Complete Phase 3: User Story 1
4. **STOP and VALIDATE**: Run quickstart V1–V4 for Rcv01 and confirm the Item default, save result, operator override and order switching
5. Deploy/demo if ready

### Incremental Delivery

1. Complete Setup + Foundational → Foundation ready
2. Add User Story 1 → Test independently via V1–V4 → Deploy/Demo (MVP!)
3. Add User Story 2 → Test independently via V7–V9 → Deploy/Demo
4. Each story adds value without breaking previous stories

### Parallel Team Strategy

With multiple developers:

1. Team completes Setup + Foundational together
2. Once Foundational is done:
   - Developer A: User Story 1 (T006–T014)
   - Developer B: User Story 2 static guards (T015–T017), then Gateway validation after US1
3. Stories complete and integrate independently

---

## Notes

- [P] tasks = different files, no dependencies
- [Story] label maps task to specific user story for traceability
- Each user story should be independently completable and testable
- Commit after each task or logical group
- Stop at any checkpoint to validate story independently
- Avoid: vague tasks, same-file conflicts, cross-story dependencies that break independence
