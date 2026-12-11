# Quickstart: Validate Show Previously Received Lots

## Prerequisites

- The local stack is running and the Gateway StatusPing reports `RUNNING`. After the edits, the project is reloaded (with the user's go-ahead for a restart).
- Test data (local only): order **Rcv01** (workOrderId 2) with 7 Receive output lots, RCV00002 and RCV00008–RCV00013, and order **0001** (workOrderId 1) with none. Before testing, record the lot events in `evidence/before.md` (read-only query on `mes.vwLotEvent`: lotEventId, lotOperationEventId, lotName, workOrderId, lotEventQty, assetPath, tStamp).
- V5–V7 **change local data** (Rcv01 lots). This is development data only. The before snapshot is the reference.

## Static checks

| # | Check | Expected |
|---|-------|----------|
| S1 | JSON parse of the LOE and `receiveMaterial` `view.json` | OK |
| S2 | Jython 2.7.4 compile (Gateway jar, `-S`) of every changed script | OK |
| S3 | `git diff -- services/ignition/projects/kanoaAPP` | empty |
| S4 | Structural diff of the LOE and `receiveMaterial` against the baseline | only the elements in [contracts](./contracts/view-interfaces.md) |

## Gateway scenarios

| # | Steps | Expected |
|---|-------|----------|
| V1 | Schedule → Rcv01 → Receive Material | Output Lots lists the 7 lots, newest first. It does not list RCV00005 or RCV00007 (FR-001, FR-002, FR-005, SC-001) |
| V2 | Schedule → 0001 | Output Lots is empty (scenario US1-2) |
| V3 | Rcv01 → Rcv01 to 0001 to Rcv01 (reopen) | Only that order's lots each time (FR-008) |
| V4 | On Rcv01, pick "At", then **+**, then add a lot | 8 rows. The DB shows the 7 earlier lot events unchanged (same lotOperationEventId, qty and tStamp), plus 1 new event (FR-003, FR-006b, SC-003) |
| V5 | Edit an **earlier** lot's qty (for example RCV00009) and save | The table shows the new qty. In the DB that lot event keeps its lotOperationEventId 1003, assetPath and tStamp, and no other lot event changed or was duplicated (FR-006, FR-006a, SC-004a) |
| V6 | Delete an **earlier** lot (for example RCV00010) | The row disappears and stays gone after reopening. Exactly one lot event is removed (FR-006, SC-004a) |
| V7 | Edit and delete the lot added in V4 | Works as before (US2-5) |
| V8 | Close, then reopen Rcv01 | The list reflects V4–V7 (US2 Independent Test) |
| V9 | Regression | The Receive lock, Output Lots visible, the + defaults (RCV, location, Order #) and input lots behave as in feature 005 (FR-007, SC-004) |
| V10 | Order # cleared in the OLE for a new lot | After saving, the lot is still listed in this visit (it is in the current event). It is not listed when the order is reopened, because it is not linked to the order (spec assumption) |

Record the results in `evidence/quickstart-results.md`, and the DB after-state in `evidence/after.md`.
