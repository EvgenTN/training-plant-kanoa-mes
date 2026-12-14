# Tasks: Default the Output Lot Item and Unit to the Order's

**Input**: Design documents from `/specs/010-default-output-lot-item/`

**Prerequisites**: plan.md (Principle VI renewed approval 2026-12-14, scope C1–C4), spec.md (FR-001–FR-008), research.md (R1–R6), data-model.md, contracts/view-interfaces.md (C1–C4), quickstart.md (S1–S4, V1–V8)

**Tests**: No automated tests were requested, and there is no Perspective harness. Verification uses static checks S1–S4 and the Gateway scenarios V1–V8.

**Paths**:
- `CCV` = `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views`
- `RM` = `CCV/training/receiveMaterial/view.json`
- `LOE` = `CCV/components/lotOperationEditor/view.json`
- `OLE` = `CCV/components/outputLotEventEditor/view.json`
- `FD` = `specs/010-default-output-lot-item`
- `SCR` = `/tmp/claude-1000/s/627831297775/scratchpad`

**Rules**:
- **JSON serializer**: edit JSON by loading it and dumping it with a serializer that matches the Designer's export: sorted keys, 2-space indent, `separators=(',', ': ')`, `ensure_ascii=False`, Gson HTML escaping of `<`, `>`, `&`, `=` and `'` as `<`, `>`, `&`, `=` and `'`, and no trailing newline. Before any edit, check that a round trip of RM, LOE and OLE is byte-identical (T002). If it is not, edit by exact text replacement instead.
- **Script style**: tabs, Jython 2.7 syntax (`has_key`, `unicode`), and short comments in the style of the existing 005 default block.
- **Scope**: never touch `kanoaAPP`. Stay within C1–C4. Do not change the pencil (edit) action, `sendOutputLotEvent`, or the `outputLotItemSelected` handler.

## Format: `[ID] [P?] [Story] Description`

## Phase 1: Setup

- [X] T001 Create and switch to branch `010-default-output-lot-item` from `main`. Leave the two Gateway-rewritten config files (`tag-provider/kanoaMES/resource.json`, `translations/resource.json`) unstaged and out of every commit.
- [X] T002 Write the serializer `SCR/tools/ignjson.py` (rules above). Record in `FD/evidence/baseline.txt` the sha256 of RM, LOE and OLE and the round-trip result for each, which must be byte-identical. Copy the three files to `SCR/baseline010/`.

---

## Phase 2: Foundational (blocks all stories)

**Purpose**: carry the order's item and unit from Receive Material into the "+" popup (C1, C2).

- [X] T003 [P] In LOE (C1), add `"itemId": null` and `"itemUnitId": null` to the root `params`. Add `propConfig` entries `params.itemId` and `params.itemUnitId`, each `{"paramDirection": "input", "persistent": true}`, the same as `params.orderNumber`.
- [X] T004 In LOE (C2), edit the Output Lots "+" button script (`root/children/2/children/1/children/1` `onActionPerformed`, the script that opens `components/outputLotEventEditor` with `'lotEventId': None`). Add `'itemId': self.view.params.itemId, 'itemUnitId': self.view.params.itemUnitId` to `params['value']`. Do not touch the pencil script (`children/2`).
- [X] T005 [P] In RM (C1), on the embedded LOE component (`root/children/7`, `path` `components/lotOperationEditor`), add `propConfig` bindings with the same shape as `props.params.orderNumber`:
  - `props.params.itemId` ← property `view.custom.order.itemId`;
  - `props.params.itemUnitId` ← property `view.custom.order.itemUnitId`;
  - each `overlayOptOut: true`.

  Also add `itemId: null` and `itemUnitId: null` to that component's static `props.params`.

**Checkpoint**: opening "+" passes `itemId` and `itemUnitId` to OLE. OLE ignores them for now.

---

## Phase 3: User Story 1 - New lot starts with the order's item (Priority: P1) 🎯 MVP

**Goal**: for a new lot, OLE opens with Item = the order's item and Unit = the order's unit, and both can be changed (FR-001, FR-002, FR-005, FR-006, FR-007, FR-008).

**Independent Test**: quickstart V1–V5 and V7.

- [X] T006 [US1] In OLE (C3), edit the `custom.lotEventInfo` binding transform. Inside `if lotEventInfo['lotEventId'] is None:`, after the serial default and before `return lotEventInfo`, add a block that does the following:
  - read `itemId = value['itemId'] if value.has_key('itemId') else None`;
  - if `itemId` is not None and `not lotEventInfo.get('itemId')`: get `item = system.kanoa.utilities.convertDatasetRowToJSON(system.kanoa.item.getItems({'itemId': itemId, 'enabled': True}), 0)`;
  - if `item` is not None and `item['itemId']` is not None: set `lotEventInfo['itemId'] = item['itemId']` and `lotEventInfo['itemPath'] = item['itemPath']`;
  - then read `itemUnitId` the same guarded way; if it is not None and `itemUnitId in [row['itemUnitId'] for row in system.dataset.toPyDataSet(system.kanoa.item.getItemUnits({'enabled': True}))]`, set `lotEventInfo['itemUnitId'] = itemUnitId`.

  Wrap the lookups in `try/except Exception` that logs through `system.util.getLogger('custom.ops.receiving')` at warn level and keeps the vendor defaults (FR-006). Show no toast. Use a comment header in the 005 style: `# Optional item/unit defaults passed by components/lotOperationEditor (training/receiveMaterial).`
- [X] T007 [US1] Check the selector key before T008. Read the `getItems` columns: is `itemPath` equal to the `path` column used by the tree selector (`treePath` default `path`)? Use `mes.vwItem` in the `kanoa` DB (read-only `sqlcmd`), or check the vendor `getItems` usage in `kanoaAPP`. Record the result in `FD/evidence/baseline.txt`. If they differ, have T006 also store `item['path']` as `lotEventInfo['itemTreePath']`, and bind T008 to that instead.
- [X] T008 [US1] In OLE (C4), on `evTreeSelector` (`root/children/1/children/1`), add a `propConfig` binding `props.params.values.path` ← property `view.custom.lotEventInfo.itemPath` (or `itemTreePath` per T007), `overlayOptOut: true`. Keep the existing static `props.params.values` and the `data` binding unchanged.

**Checkpoint**: V1–V5 and V7 pass. The MVP is done.

---

## Phase 4: User Story 2 - Existing behavior elsewhere is unchanged (Priority: P2)

**Goal**: editing existing lots and other callers behave as before (FR-003, FR-004).

**Independent Test**: quickstart V6 and V8.

- [X] T009 [US2] Review the T006 diff. The new block must sit only inside the `lotEventId is None` branch and do nothing when `itemId` is absent or None. The pencil (edit) script in LOE must still pass no `itemId` or `itemUnitId`. Confirm by `git diff` that only the C1–C4 elements changed in RM, LOE and OLE (quickstart S4). Fix any extra change.
- [X] T010 [US2] Check for loops in the T008 binding, against R3. Read the vendor selector's `custom.params` onChange: an empty `path` must set `setPath` and stop, and a path that is not in the data must be skipped. Confirm the OLE `outputLotItemSelected` handler writes only `itemId` and `itemPath`, so a re-sent selection makes no further change. Record the reasoning in `FD/evidence/static-checks.md`.

---

## Phase 5: Polish & Verification

- [X] T011 [P] Run the static checks into `FD/evidence/static-checks.md`:
  - **S1**: JSON parse of RM, LOE and OLE;
  - **S2**: Jython 2.7.4 compile, with the Gateway jar in `training-kanoa-mes-yp_kanoa_1`, `-S` and `java.io.File` listing as in 009, of the LOE "+" script and the OLE `lotEventInfo` transform;
  - **S3**: `git diff --stat main -- services/ignition/projects/kanoaAPP` is empty;
  - **S4**: the structural diff shows only C1–C4.
- [X] T012 Restart the Gateway. **Ask the user first.** Run `gwcmd.sh -r` in `training-kanoa-mes-yp_kanoa_1` and wait until StatusPing is RUNNING. Check the logs since the restart for errors from LOE, OLE or receiveMaterial. Record in `FD/evidence/gateway-checks.md`.
- [ ] T013 The user runs quickstart V1–V8 in `kanoaCustom`. Record the results, plus any lot ids created, in `FD/evidence/quickstart-results.md`. Check V2 and V3 with a read-only query of the new lots' `itemId` and `itemUnitId`.
- [X] T014 [P] Write `FD/evidence/pr-notes.md`: summary, the Principle VI renewed approval (2026-12-14, C1–C4), and the Testing section (S1–S4, V1–V8).
- [ ] T015 Mark the tasks `[X]` and add an "Implementation notes" section to `FD/tasks.md` covering deviations and open items.

---

## Dependencies & Execution Order

- T001 → T002 → T003 and T005 in parallel (different files) → T004 (same file as T003) → T006 → T007 → T008 → T009 and T010 → T011 → T012 → T013 → T015. T014 can run in parallel with T012 and T013.
- T006 and T008 both edit OLE, so they run in sequence.
- US2 only reviews the US1 changes, so it follows US1.

## Parallel Examples

- T003 (LOE) and T005 (RM).
- T011 (static checks) and T014 (PR notes).

## Implementation Strategy

- **MVP**: T001–T008 plus a Gateway restart and V1, V2, V7.
- **One PR**: ship US1 and US2 together. US2 has no code of its own; it verifies the edit and existing behavior.
