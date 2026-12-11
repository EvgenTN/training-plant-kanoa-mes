# Quickstart: Validate Receive Material Due Date

## Prerequisites

- The local stack is running (`podman ps` shows `training-kanoa-mes-yp_kanoa_1` and `_db_1`), and the Gateway StatusPing returns `RUNNING`.
- At least 3 production orders in status **Scheduled** or **In Progress** with **different** due dates inside the schedule window, plus one eligible order **without** a due date if one can be created or found. Record them in `evidence/orders.md`.
- After the script change, the Gateway has picked up `KANOA_SCRIPTS` (Designer save, or a scan, or a restart with `gwcmd.sh -r`).

## Static checks (no Gateway)

| # | Command | Expected |
|---|---------|----------|
| S1 | `python3 -m json.tool <receiveMaterial view.json> >/dev/null` | exit 0 |
| S2 | `python2 -m py_compile` (or a Jython 2.7 compile) of `receiving/code.py`. If no Python 2 is available, run `python3 -c "import ast; ast.parse(open(p).read())"` and also compile the changed lines under Jython in the Gateway script console | no syntax error |
| S3 | `git diff --stat` | only `receiving/code.py`, `training/receiveMaterial/view.json` (kanoaCustomCore) and the spec files. **No** `kanoaAPP` path |
| S4 | `grep -c '"Schedule Date"' <view.json>` | `0` |

## Gateway scenarios (Perspective session)

| # | Steps | Expected |
|---|-------|----------|
| V1 | Open Receiving Orders Schedule and note the Due Date of order A. Select A and press Receive. | Receive Material shows **Due Date** = the same `MM/DD/YYYY` as the schedule (FR-001, FR-002, FR-003) |
| V2 | Back to the schedule. Repeat with orders B and C (different due dates). | Each screen shows its own order's date. Nothing is left over from the previous order (FR-005, SC-001) |
| V3 | For each of A, B and C, compare the dates character by character. | Same calendar day. No ±1-day shift (R4 time zone risk) |
| V4 | Open an eligible order without a due date. | Due Date shows `Unavailable`. The rest of the header and the receive action work (FR-004, SC-003) |
| V5 | Inspect the whole header. | No "Schedule Date" or "Scheduled date" caption (SC-002). Order #, description, material, quantities, status and notes are unchanged against a screenshot taken before the change (FR-006, SC-004) |
| V6 | Try to click or type into Due Date. | Not editable (FR-007) |
| V7 | Change order A's due date in the Kanoa order editor, then reopen it from the schedule (refresh the schedule first). | The new date is shown (FR-005) |
| V8 | The schedule screen itself. | Columns and values are unchanged (FR-006) |

Record the results in `evidence/quickstart-results.md`: date, scenario, PASS or FAIL, and a note.
