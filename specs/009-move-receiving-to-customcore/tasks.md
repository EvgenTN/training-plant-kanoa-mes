# Tasks: Move Receiving Scripts to Kanoa Custom Core

**Input**: Design documents from `/specs/009-move-receiving-to-customcore/`

**Prerequisites**: plan.md, spec.md (FR-001–FR-012, clarified 2026-12-14), research.md (R1–R8), data-model.md, contracts/receiving-module.md, quickstart.md (S1–S10, G1–G3, P1–P8)

**Tests**: No automated tests were requested, and no Ignition test harness exists. Verification uses the static checks, the Gateway checks and the Perspective scenarios in quickstart.md, compared against a before-snapshot.

**Paths**:
- `PRJ` = `services/ignition/projects`
- `OLD` = `PRJ/KANOA_SCRIPTS/ignition/script-python/kanoaScripts/custom/ops/receiving`
- `NEW` = `PRJ/kanoaCustomCore/ignition/script-python/custom/ops/receiving`
- `CCV` = `PRJ/kanoaCustomCore/com.inductiveautomation.perspective/views`
- `MESV` = `PRJ/kanoaMES/com.inductiveautomation.perspective/views`
- `FD` = `specs/009-move-receiving-to-customcore`

**Rules**:
- Use `git mv` and `git rm` for every move and delete, so history is kept.
- Make view path changes as a literal byte-level replacement of `kanoaScripts.custom.ops.receiving` with `custom.ops.receiving`. Do not re-serialize the JSON; the dotted path contains no characters that need escaping. Keep the files' existing formatting and missing trailing newline.
- Never touch `PRJ/kanoaAPP` or the other `PRJ/KANOA_SCRIPTS/.../kanoaScripts/custom/*` modules (asset, erp, erpExamples, import, items, lots, quality, stubs). Never touch the 2 `kanoaScripts.custom.ops.erp` calls in `CCV`.
- Do not change any function body, signature or message in `code.py`. The only allowed edit is the logger name (R5).

## Format: `[ID] [P?] [Story] Description`

## Phase 1: Setup

- [X] T001 Create and switch to branch `009-move-receiving-to-customcore` from `main` (`git switch -c 009-move-receiving-to-customcore`). Leave the two pre-existing uncommitted changes (`services/ignition/config/.../tag-provider/kanoaMES/config.json`, `.../translations/resource.json`) unstaged and out of every commit.
- [X] T002 Record the baseline in `FD/evidence/baseline.txt`:
  - the sha256 of `OLD/code.py`, `OLD/resource.json` and the 5 caller views in `CCV` (`training/pendingTransfers`, `training/receiveMaterial`, `training/receivingOrdersSchedule`, `training/receivingOrdersSchedule_ai_old`, `views/receivingOrdersSchedule`);
  - the output of `grep -rc "kanoaScripts.custom.ops.receiving" PRJ --include=view.json | grep -v ":0"`;
  - the file list of `MESV/training/` and `MESV/kanoa/core/dbp/widgets/welcomeWidget/`.
- [X] T003 [P] (SKIPPED at user request 2026-12-14) The user runs quickstart P1–P7 on the current stack in the `kanoaCustom` session, before any change. P1 there starts at the Schedule, because the link is still in `kanoaMES`. Record orders listed, due dates, statuses, received quantities and pending transfers in `FD/evidence/before.md`. Note which order is used for the receive and confirm scenarios, because confirm closes it.

---

## Phase 2: Foundational (blocks all stories)

**Purpose**: make the move comply with the constitution before any resource moves (FR-009, R7).

- [X] T004 Amend `.specify/memory/constitution.md` from 1.1.0 to 1.2.0:
  - **Principle II**: `KANOA_SCRIPTS` holds reusable scripts and the vendor-provided `kanoaScripts.custom.*` hook modules, which are customized in place. New client-specific script modules and views MUST go in `kanoaCustomCore`, the inheritable client core, which the runnable project `kanoaCustom` inherits. Add `kanoaCustom` (parent `kanoaCustomCore`) to the description of runnable projects.
  - **Principle VI**: replace "MUST live in `KANOA_SCRIPTS` unless it is strictly project-local" with "MUST live in `kanoaCustomCore` unless it customizes a vendor-provided hook module in `KANOA_SCRIPTS`".
  - **Workflow step 3**: same rule as Principle VI.
  - **Sync Impact Report**: 1.1.0 → 1.2.0, modified principles II and VI, modified section Development Workflow, follow-up TODO "none".
  - **Version line**: `**Version**: 1.2.0 | **Ratified**: 2026-11-13 | **Last Amended**: 2026-12-14`.

**Checkpoint**: the constitution now names `kanoaCustomCore` as the home of client code.

---

## Phase 3: User Story 1 - Operators keep receiving material without any change (Priority: P1) 🎯 MVP

**Goal**: the module runs from `kanoaCustomCore` as `custom.ops.receiving`, and every receiving screen in `kanoaCustom` works as before (FR-001–FR-004, FR-007, FR-008).

**Independent Test**: after a Gateway restart, quickstart P2–P7 in `kanoaCustom` match `FD/evidence/before.md`.

- [X] T005 [US1] Move the module: `mkdir -p PRJ/kanoaCustomCore/ignition/script-python/custom/ops`, then `git mv OLD NEW`. `NEW` must contain only `code.py` and `resource.json`. Keep `resource.json` unchanged (scope `A`, `hintScope 2`, `overridable: true`). Do not add a `resource.json` to the `custom/` or `custom/ops/` folders (R2).
- [X] T006 [US1] In `NEW/code.py`, change `getLogger()` to return `system.util.getLogger('custom.ops.receiving')` instead of `'kanoaScripts.receiving'`. Add an `Updated` line to its docstring: `2026-12-14: Logger renamed after move to kanoaCustomCore.` Change nothing else in the file.
- [X] T007 [P] [US1] In `CCV/training/receiveMaterial/view.json`, replace every `kanoaScripts.custom.ops.receiving` with `custom.ops.receiving`.
- [X] T008 [P] [US1] In `CCV/training/pendingTransfers/view.json`, replace every `kanoaScripts.custom.ops.receiving` with `custom.ops.receiving`.
- [X] T009 [P] [US1] In `CCV/training/receivingOrdersSchedule/view.json`, replace every `kanoaScripts.custom.ops.receiving` with `custom.ops.receiving`.
- [X] T010 [US1] Check that `python3 -c "import json,sys;[json.load(open(p)) for p in sys.argv[1:]]"` parses the three files changed in T007–T009. Check that `grep -c "kanoaScripts.custom.ops.receiving"` returns 0 for each. Check that `git diff --word-diff` shows only the path token changed.

**Checkpoint**: the main receiving screens call the new path. Run the US1 independent test after the Gateway restart (T018).

---

## Phase 4: User Story 2 - Client logic lives only in the client project (Priority: P2)

**Goal**: the shared project holds no receiving logic, the `kanoaMES` duplicates are gone, and the Receiving entry point lives with the screens (FR-001, FR-005, FR-010, FR-011; R4).

**Independent Test**: quickstart S3, S4, S5, S8 and S10 pass. In a `kanoaMES` session, Home shows the vendor widget and no errors (G3).

- [X] T011 [US2] Delete the `kanoaMES` training copies: `git rm -r MESV/training`. This removes `pendingTransfers`, `receiveMaterial`, `receivingOrdersSchedule`, `receivingOrdersSchedule_ai_old`, `receiveMaterialSections/orderInformation` and `receiveMaterialSections/operatorInputs`.
- [X] T012 [US2] Move the welcome-widget override: `mkdir -p CCV/kanoa/core/dbp/widgets`, then `git mv MESV/kanoa/core/dbp/widgets/welcomeWidget CCV/kanoa/core/dbp/widgets/welcomeWidget`. Do not change its content. Remove any `MESV/kanoa/...` folders left empty.
- [X] T013 [US2] Check that `MESV` contains no `training` and no `kanoa/core/dbp/widgets/welcomeWidget`. Check that `ls PRJ/KANOA_SCRIPTS/ignition/script-python/kanoaScripts/custom/ops` lists asset, erp, erpExamples, import, items and lots only. Check that `git diff --stat main -- PRJ/kanoaAPP` is empty.

**Checkpoint**: `KANOA_SCRIPTS` and `kanoaMES` hold no Training Plant receiving resources.

---

## Phase 5: User Story 3 - No screen is left pointing to the old location (Priority: P3)

**Goal**: no resource in the repository still uses the old path (FR-004, FR-006).

**Independent Test**: quickstart S1 and S2 return no matches. P8 opens both leftover views without script errors.

- [X] T014 [P] [US3] In `CCV/training/receivingOrdersSchedule_ai_old/view.json`, replace every `kanoaScripts.custom.ops.receiving` with `custom.ops.receiving`.
- [X] T015 [P] [US3] In `CCV/views/receivingOrdersSchedule/view.json`, replace every `kanoaScripts.custom.ops.receiving` with `custom.ops.receiving`.
- [X] T016 [US3] Check that both files from T014–T015 parse as JSON. Check that `grep -rn "kanoaScripts.custom.ops.receiving" services/` and `grep -rn "kanoaScripts.receiving" services/` both return nothing.

**Checkpoint**: zero references to the old path remain (SC-002).

---

## Phase 6: Polish & Verification

- [X] T017 [P] Run quickstart S1–S10 and record the commands and results in `FD/evidence/static-checks.md`. S7: compile `NEW/code.py` with the Gateway's Jython 2.7 (for example `java -jar` with the Jython jar inside the kanoa container, or `podman exec` into it). S9: `git diff main -M --stat` shows `code.py` as a rename, and its content diff is only the T006 lines.
- [X] T018 Restart the Gateway. **Ask the user first.** Find the kanoa container with `podman ps`, then run `gwcmd.sh -r` in it. Wait until StatusPing returns RUNNING. Run G1 (no script errors for `kanoaCustomCore` or `kanoaCustom`, and no `ImportError` or `AttributeError` mentioning `receiving`) and record the result in `FD/evidence/gateway-checks.md`.
- [X] T019 (PARTIAL: P6 confirmed by log, see evidence/after.md) The user runs G2, G3 and P1–P8 in `kanoaCustom`, comparing against `FD/evidence/before.md`. Record the results in `FD/evidence/after.md`. P4 must show log entries under `custom.ops.receiving`.
- [X] T020 [P] Write `FD/evidence/pr-notes.md`. Include:
  - a summary;
  - the constitution amendment 1.1.0 → 1.2.0, which needs maintainer approval;
  - the logger rename `kanoaScripts.receiving` → `custom.ops.receiving`;
  - the operator-visible change: the Receiving link moves from the `kanoaMES` home to the `kanoaCustom` home;
  - the deleted `kanoaMES` views;
  - the Testing section (S1–S10, G1–G3, P1–P8).
- [X] T021 Mark the tasks `[X]` and add an "Implementation notes" section to `FD/tasks.md` covering deviations and open items. One open item: later cleanup of the unreferenced views `training/receivingOrdersSchedule_ai_old` and `views/receivingOrdersSchedule`.

---

## Dependencies & Execution Order

- **Setup** (T001 → T002, T003 in parallel with T002) → **Foundational** (T004) → stories.
- **US1**: T005 → T006. T007, T008 and T009 can run in parallel after T005. T010 runs after T007–T009.
- **US2**: depends on T005 (the module has left `KANOA_SCRIPTS`). T011 and T012 can run in either order, then T013. US2 does not depend on US1's view edits.
- **US3**: independent of US1 and US2 view edits. T014 and T015 can run in parallel, then T016. T016's repo-wide grep only passes once T007–T009 and T011 are also done.
- **Polish**: T017 after T010, T013 and T016. Then T018 → T019 → T021. T020 can run in parallel with T018 and T019.

```text
T001 → T002 ┬→ T004 → T005 → T006
       T003 ┘           ├→ T007 ┐
                        ├→ T008 ├→ T010 ┐
                        ├→ T009 ┘       │
                        ├→ T011 → T012 → T013 ┤
                        └→ T014, T015 → T016 ─┴→ T017 → T018 → T019 → T021
                                                 T020 ┘
```

## Parallel Examples

- **US1**: T007, T008 and T009 (three different view files).
- **US3**: T014 and T015 (two different view files).
- **Across stories, after T005**: T007–T009, T011–T012 and T014–T015 all touch different files.

## Implementation Strategy

- **MVP (US1)**: T001–T010 plus a Gateway restart and P2–P7. Receiving works from the new location. At this point the `kanoaMES` copies still exist and still call the old path, so they would break; US2 removes them. Ship US1–US3 together in one PR, because the old path disappears in T005.
- **Single PR**: all three stories and the constitution amendment go in one PR (plan, Constitution Check). Commit in steps: amendment (T004), module move with callers (T005–T010), `kanoaMES` cleanup (T011–T013), leftover views (T014–T016), then evidence.

## Implementation notes (2026-12-14)

- **T003 skipped** at the user's request. There is no before-snapshot; results are compared with the expected behavior from features 001–008.
- **Deviation**: `training/receiveMaterial` had a view script (`orderLotCount`) that called `system.util.getLogger('kanoaScripts.receiving')` directly. It was renamed to `custom.ops.receiving` so all receiving logs share one name (FR-008, quickstart S2).
- **S7** used the Gateway's `jython-ia-2.7.4.0.jar` with `-S` (no site module) and `java.io.File` for listing, because the jar run alone has no stdlib.
- **Partial runtime verification**: P6 (confirm receipt) succeeded under logger `custom.ops.receiving`. P4, P5, P7, P8, G2 and G3 were not reported. See `evidence/after.md`.
- **Errors that already existed** (not from this change): Kanoa `checkAssetSchedule` at startup, the vendor `assetSelector` AttributeError, and `OutOfMemoryError` loading the `kanoaCustom` project (heap 1 GB).
- **Open items**:
  - Clean up the unreferenced views `training/receivingOrdersSchedule_ai_old` and `views/receivingOrdersSchedule` in `kanoaCustomCore`.
  - Consider raising the Gateway heap.
