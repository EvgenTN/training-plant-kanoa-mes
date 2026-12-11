# Tasks: Receive Material Due Date

**Input**: Design documents from `/specs/006-receive-material-due-date/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/order-summary-and-label.md, quickstart.md

**Tests**: No automated tests were requested, and there is no automated Perspective harness. Verification is the static checks and the Gateway scenarios in quickstart.md.

**Paths used below**:
- `SCRIPT` = `services/ignition/projects/KANOA_SCRIPTS/ignition/script-python/kanoaScripts/custom/ops/receiving/code.py`
- `RMVIEW` = `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/training/receiveMaterial/view.json`
- `FD` = `specs/006-receive-material-due-date`

## Format: `[ID] [P?] [Story] Description`

## Phase 1: Setup

- [X] T001 Record the baseline in `FD/evidence/baseline.txt`:
  - the sha256 of `SCRIPT` and `RMVIEW`;
  - `git status --short` for both (`RMVIEW` already has uncommitted user edits, which must be kept);
  - the current `lblScheduleLabel.props.text` and `lblScheduleValue` transform code;
  - a copy of `RMVIEW` in the scratchpad, as the comparison base for the round trip.
- [X] T002 [P] Find eligible test orders and record them in `FD/evidence/orders.md`: at least 3 orders in status Scheduled or In Progress with different `dueDate` values, plus one with a NULL due date if one exists. Look them up read-only in SQL Server (password from `.env` via `SQLCMDPASSWORD`, never printed).

## Phase 2: Foundational

- [X] T003 Confirm that the round-trip serializer (`scratchpad/tools/ignjson.py`: sorted keys, 2-space indent, Gson escapes `=`→`=`, `'`→`'`, `<`→`<`, `>`→`>`, `&`→`&`, no trailing newline) reproduces `RMVIEW` byte for byte before any edit.

**Checkpoint**: The baseline is saved and the serializer is proven, so the view can be edited safely.

## Phase 3: User Story 1 - See the order's due date while receiving (Priority: P1) 🎯 MVP

**Goal**: The Receive Material header shows a field captioned "Due Date" with the same date as the schedule's Due Date column. It shows "Unavailable" when there is none.

**Independent Test**: Run quickstart V1–V6 for orders A, B and C, and for the order without a due date.

### Implementation for User Story 1

- [X] T004 [P] [US1] In `SCRIPT`, function `_orderSummary`:
  - Add `'dueDate': order.get('dueDate')` to the returned dict, after `'status'`. The value is passed through as is: "Date or `None`… Validation: none. The value is display-only."
  - Add the docstring line `2026-12-11: Added dueDate for the Receive Material header.` under `Updated:`.
  - Keep tab indentation, and leave all other keys unchanged (contract C1, "Additive only").
- [X] T005 [US1] In `RMVIEW`, set `flxCntSchedule/lblScheduleLabel` `props.text` from `"Schedule Date"` to `"Due Date"`. Keep the component names, as research R5 decides.
- [X] T006 [US1] In `RMVIEW`, replace the `flxCntSchedule/lblScheduleValue` `props.text` binding's script transform `code`, keeping the binding path `view.custom.order.dueDate`, with a tab-indented Jython 2.7 transform that follows contract C2:

  | Input | Output |
  |-------|--------|
  | `None` or blank string | `'Unavailable'` |
  | `java.util.Date` | `system.date.format(value, 'MM/dd/yyyy')` |
  | `int` or `long` | `system.date.format(system.date.fromMillis(long(value)), 'MM/dd/yyyy')` |
  | string with length ≥ 10 and `-` at positions 4 and 7 | `'%s/%s/%s' % (t[5:7], t[8:10], t[0:4])` |
  | any other string | the trimmed text |
  | an exception | `unicode(value)` |

  Write the file with the serializer from T003.
- [X] T007 [US1] Run static checks S1–S4 from `FD/quickstart.md`:
  - JSON parses;
  - `SCRIPT` and the new transform compile under Python 2 or Jython syntax (Python 3 `ast` as a fallback, then confirm in the Gateway);
  - `git diff` shows only `SCRIPT`, `RMVIEW` and `FD`, with no `kanoaAPP` path;
  - `"Schedule Date"` count is 0.

  Also confirm, with a structural JSON diff against the T001 copy, that only those two properties changed in `RMVIEW`. Record everything in `FD/evidence/static-checks.md`.
- [X] T008 [US1] Reload the Gateway project so it picks up `KANOA_SCRIPTS` and the view (scan or Designer save; if needed `podman exec training-kanoa-mes-yp_kanoa_1 /usr/local/bin/ignition/gwcmd.sh -r`). Check that StatusPing reports `RUNNING` and that the logs show no new errors from `ops.receiving` or `training/receiveMaterial`.
- [ ] T009 [US1] Run Gateway scenarios V1–V8 from `FD/quickstart.md` in a Perspective session. This includes V3, the ±1-day time zone check, and V7, the fresh-value check after a due date edit. Record PASS or FAIL for each in `FD/evidence/quickstart-results.md`. This needs the user, because there is no browser or API token here.

**Checkpoint**: User Story 1 is complete and verified.

## Phase 4: Polish & Cross-Cutting Concerns

- [X] T010 [P] Write the PR description Testing section in `FD/evidence/pr-notes.md` (Principle V):
  - the commands and results of S1–S4 and V1–V8;
  - a note that `getScheduledReceivingOrders` entries now also carry `dueDate`, an additive change (research R3).
- [ ] T011 Mark all completed tasks `[X]` in `FD/tasks.md`, and add an "Implementation notes" section covering any deviations and any open tasks that wait on the user.

## Dependencies & Execution Order

- T001 → T003 → T005 → T006 → T007 → T008 → T009 → T010 → T011
- T002 can run in parallel with T001 and T003. It only has to finish before T009.
- T004 touches a different file, so it can run in parallel with T003, T005 and T006. It must finish before T007.

## Parallel Example: User Story 1

```text
Together: T004 (SCRIPT) and T005 → T006 (RMVIEW, sequential because it is the same file)
```

## Implementation Strategy

There is a single story, so the MVP is the whole feature. Finish Phases 1–3, stop at the checkpoint for the user's Gateway validation (T009), then finish Polish.

## Implementation notes (2026-12-11)

- **Deviation in T006**: the transform also converts the date from the Gateway time zone to the session's. The Gateway runs in **UTC**, the operator's browser is in **UTC+2**, and both eligible orders store their due date at 22:00 UTC, which is midnight local time. Plain `system.date.format` would have shown the day before the schedule's date (risk R4, confirmed). The fix uses the native Kanoa call `system.kanoa.date.getClientOffsetMinsFromGateway(self.session.props.device.timezone.id, date)` and `addMinutes(date, -offset)`, copied from the vendor `kanoa/cmms/events/workOrderEvent` due-date label. If the offset lookup fails, the date is formatted without the shift.
- **T002**: only 2 eligible orders exist (`evidence/orders.md`). V2 needs a third order with a different due date, and V4 needs one with no due date; create them in the Kanoa order editor if those checks are required.
- **T008**: the Gateway was restarted at 10:20 UTC with `gwcmd.sh -r`, with the user's approval. StatusPing reports `RUNNING`, and the startup logs show no errors from `ops.receiving` or `receiveMaterial`. The three "Error migrating table" lines appear on every startup since 2026-12-08 and are unrelated.
- **Open**: T009 (V1–V8 in Perspective) needs the user. T011 is finished once these are done.
