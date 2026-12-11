# Quickstart / Validation: 008

## Prerequisites

- Local stack up; Gateway restarted after the change (ask first).
- Test order **Rcv01** (workOrderId 2, Scheduled, lots at `Training Plant\Receiving\TRUCK01`).
- Test order **0001** (workOrderId 1, Scheduled, no lots).
- At least one eligible tank, e.g. `Training Plant\Bulk Storage\TK102`.
- Confirm **closes the order**, which can't be undone from the UI. Take the DB before-snapshot (lot activity per lot of Rcv01, order statuses) into `evidence/before.md`. To repeat a test, a supervisor sets the status back with the native Kanoa order editor.

## Static checks (no Gateway)

| # | Check | Expected |
|---|---|---|
| S1 | JSON parse of `receiveMaterial/view.json` | OK |
| S2 | Jython 2.7.4 compile of `receiving/code.py` and every changed view script | OK |
| S3 | `git diff --stat` on `kanoaAPP`, `lotOperationEditor`, `outputLotEventEditor` | empty |
| S4 | Structural diff of RM vs baseline | only C3 elements changed |

## Perspective scenarios

| # | Steps | Expected |
|---|---|---|
| V1 | Open **0001** (no lots) | Confirm hidden; still hidden after selecting a tank |
| V2 | 0001: select tank, add one lot with **+** | Confirm appears without reload |
| V3 | 0001: delete that lot | Confirm hides |
| V4 | 0001: add a lot, clear tank selection | Confirm hidden; reselect tank → shown |
| V5 | Open **Rcv01**, no tank | Confirm hidden (lots exist) |
| V6 | Rcv01: select TK102, click Confirm **once** | No dialog. Success toast with lot count and tank name. The Home page opens. |
| V7 | After V6: DB check | Every Rcv01 lot has its quantity at TK102 and none at TRUCK01. Each move is a Transfer event by the operator. Rcv01 status is **Closed**. |
| V8 | Open the receiving schedule | Rcv01 no longer listed |
| V9 | Actual Qty field | Still shown as before. The value typed doesn't affect Confirm. |
| V10 | Failure: on 0001 with 2 lots, move one lot's quantity away first (or disable its source asset), then Confirm | Warning toast names that lot. The other lot is in the tank. 0001 is still Scheduled. You stay on the page. |
| V11 | Fix V10's cause, Confirm again | Only the remaining lot is moved, then the order closes and Home opens |
| V12 | Double click Confirm quickly (fresh order) | Exactly one Transfer per lot; one status change |

## DB evidence

Take the after-snapshot (same queries as before) into `evidence/after.md`. Check that only the transfers and the status change of the tested orders were added. Record everything in `evidence/quickstart-results.md`.
