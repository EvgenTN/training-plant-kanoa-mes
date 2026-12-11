# Tasks: Confirm Receipt, Transfer Lots and Close the Order

**Input**: Design documents from `/specs/008-confirm-receipt-close-order/`

**Prerequisites**: plan.md (Principle VI approved 2026-12-11, items 1–3), spec.md, research.md (R1–R7), data-model.md, contracts/confirm-receipt.md (C1–C4), quickstart.md (S1–S4, V1–V12)

**Tests**: No automated tests were requested, and there is no Perspective harness. Verification uses the static checks S1–S4 and the Gateway scenarios V1–V12 with database before/after snapshots.

**Paths**:
- `RCV` = `services/ignition/projects/KANOA_SCRIPTS/ignition/script-python/kanoaScripts/custom/ops/receiving/code.py`
- `RMVIEW` = `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/training/receiveMaterial/view.json`
- `LOE` / `OLE` = `.../views/components/lotOperationEditor/view.json` and `.../views/components/outputLotEventEditor/view.json` (read-only)
- `FD` = `specs/008-confirm-receipt-close-order`
- `TOOLS` = `/tmp/claude-1000/s/988902573600/scratchpad/tools` (`ignjson.py` serializer)

**Rules**:
- JSON edits are loaded and dumped with `ignjson` (sorted keys, 2-space indent, Gson escapes, no trailing newline).
- Scripts use tabs, Jython 2.7 syntax, and docstrings with Args, Returns and Updated (`2026-12-11: …`).
- Never touch `kanoaAPP`, `LOE` or `OLE`.
- Stay within the approved scope (plan.md, Principle VI items 1–3).

## Format: `[ID] [P?] [Story] Description`

## Phase 1: Setup

- [X] T001 Record the baseline in `FD/evidence/baseline.txt`: the sha256 and `git status --short` of `RCV`, `RMVIEW`, `LOE` and `OLE`, with copies of `RCV` and `RMVIEW` in `scratchpad/baseline008/`. Confirm that a round trip of `RMVIEW` through `ignjson` is byte-identical.
- [X] T002 [P] Take the read-only DB before-snapshot into `FD/evidence/before.md`:
  - order statuses for workOrderId 1 and 2;
  - every Receive output lot event of those orders (lotEventId, lotId, lotName, qty, assetPath);
  - the current lot activity per lot and location (`mes.vwLotEvent` grouped, or `getLotActivity` equivalent);
  - the `Closed` workOrderStatusId and the `Transfer` lotOperationId.

## Phase 2: Foundational (blocks US2 and US3)

- [X] T003 In `RCV`, extend `_performTransfer(lotId, truckAssetId, tankAssetId, qty, userId, configuration, sourceBasePath='Training Plant\\Receiving')` and `_performTransferLocked(..., sourceBasePath='Training Plant\\Receiving')` (contract C2):
  - the source check uses `_getEligibleAsset(truckAssetId, sourceBasePath)`;
  - `_performTransfer` passes the argument through;
  - add an `Updated: 2026-12-11` docstring line.
  With the default, the behaviour must be unchanged: `receiveOrder` and `retryTransfer` are not edited.

## Phase 3: User Story 1 – Confirm visible only when it can complete (P1) 🎯 MVP

**Goal**: Confirm shows exactly when the order has ≥1 lot and a tank is selected (FR-001, FR-002, FR-003).
**Independent test**: quickstart V1–V5.

- [X] T004 [US1] In `RMVIEW`, add the view custom property `custom.orderLotCount` (default 0) with a property binding on `view.custom.order.workOrderId` and a script transform:
  - return 0 when the value is blank;
  - otherwise return `len` of the rows of `system.kanoa.lot.getLotEvents({'workOrderId': int(value), 'lotOperationName': 'Receive', 'itemSourceName': 'output'})`, using `rowCount` for a dataset;
  - return 0 on an exception, after logging through `system.util.getLogger('kanoaScripts.receiving')` (research R1).
- [X] T005 [US1] In `RMVIEW`, add the root message handler `lotUpdate` (pageScope true, sessionScope false, viewScope false). Its body is `self.view.refreshBinding('custom.orderLotCount')`.
- [X] T006 [US1] In `RMVIEW` `root/flxCntActions/btnSubmit`:
  - add a `position.display` expression binding `{view.custom.orderLotCount} > 0 && !isNull({view.custom.tankAssetId})`;
  - replace the `props.enabled` binding with property `view.custom.submitting` and the transform `return not value` (Q2 = D removes the target rule);
  - keep the text "Confirm" and the styles.

**Checkpoint**: V1–V5 can run before US2 (Confirm still does the old action until T008).

## Phase 4: User Story 2 – Confirm transfers the lots, closes the order, goes Home (P1)

**Goal**: FR-004 to FR-007 and FR-010 to FR-016.
**Independent test**: quickstart V6–V9 and V12.

- [X] T007 [US2] In `RCV`, add `confirmOrderReceipt(workOrderId, tankAssetId, authUser)` after `retryTransfer`, following contract C1 steps 1–10:
  1. Validate the int inputs, then get `getAuthenticatedUserId`.
  2. Run under `_acquireOrderLock`, released in `finally`.
  3. Load the order with `_getOrder`. If its status is `Closed`, return `ALREADY_CLOSED`. If it is not `Scheduled` or `In Progress`, return `NOT_ELIGIBLE`.
  4. Check the tank with `_getEligibleAsset(tank, 'Training Plant\\Bulk Storage')`, or return `VALIDATION_ERROR`.
  5. Load `_getTransferConfiguration()`.
  6. Collect the distinct lotIds and names of the order's Receive output lot events. If there are none, return `VALIDATION_ERROR`.
  7. For each lot, call `getLotActivity({'lotId', 'hasQty': True})`:
     - no positive row anywhere: add it to notMoved ("no quantity left");
     - a row at the tank: add it to alreadyInTank;
     - any other positive row: `_performTransfer(lotId, row assetId, tank, qty, userId, configuration, 'Training Plant')`. SUCCESS goes to moved; anything else goes to notMoved with the result message.
  8. If notMoved is not empty, return `PARTIAL_TRANSFER`, with a message listing `lotName: reason`.
  9. Get the Closed ID with `getProductionOrderStates({'workOrderStatusName': 'Closed'})`, then call `system.kanoa.order.updateProductionOrderField(workOrderId, 'workOrderStatusId', closedId, userId)`. Re-read the order. If it is not Closed, or an exception occurred, return `CLOSE_FAILED`.
  10. Return `SUCCESS`, with the message "N lot(s) moved to <tank>. Order <name> closed." and the data from C1.

  Log the start, each transfer and the close (R7). Wrap unexpected errors as `ERROR` with the IDs logged. Docstring: `Updated: 2026-12-11: Initial implementation (feature 008).`
- [X] T008 [US2] In `RMVIEW` `btnSubmit.onActionPerformed`, replace the script:
  - return if `submitting`;
  - if there is no order or tank, show a warning toast and return;
  - otherwise call `system.perspective.sendMessage('confirmReceiveOrder', {}, scope='page')`.
  There is no popup (Q1 = B).
- [X] T009 [US2] In `RMVIEW`, replace the body of the root handler `confirmReceiveOrder`. Keep the RLock or `submitting` guard, drop the `priorResult` SUCCESS short-circuit, and set `submitting`/`loading` with reset in `finally`. Call `kanoaScripts.custom.ops.receiving.confirmOrderReceipt(workOrderId, self.view.custom.tankAssetId, self.session.props.auth.user)`, then store it in `custom.result`.
  - On `SUCCESS`: `system.kanoa.toast.show({'type': 'success', 'message': result['message']})`, then `system.perspective.navigate('/')`.
  - Otherwise: a `system.kanoa.toast.show` warning with the message, `custom.errorMessage` set to the message, and `self.view.refreshBinding('custom.orderLotCount')`.
  - On an exception: log it and show a warning toast saying the outcome is uncertain.

## Phase 5: User Story 3 – A failed transfer never closes the order (P2)

**Goal**: FR-008 and FR-009, plus the CLOSE_FAILED path.
**Independent test**: quickstart V10–V11.

- [X] T010 [US3] Review T007 and T009 against US3 and record the result in `FD/evidence/static-checks.md`:
  - PARTIAL_TRANSFER never reaches the close step;
  - a rerun skips lots already in the tank;
  - CLOSE_FAILED leaves the lots in place and a rerun only closes;
  - the page stays open on every non-SUCCESS status.
  Fix any gap in `RCV` or `RMVIEW`.

## Phase 6: Polish & Verification

- [X] T011 [P] Run the static checks into `FD/evidence/static-checks.md`:
  - S1: JSON parse of `RMVIEW`;
  - S2: Jython 2.7.4 compile of `RCV` and of every changed `RMVIEW` script (the transform, `lotUpdate`, `btnSubmit`, `confirmReceiveOrder`), using the Gateway's Jython jar;
  - S3: `git diff --stat` of `kanoaAPP`, `LOE` and `OLE` is empty;
  - S4: a structural diff of `RMVIEW` against the baseline shows only the C3 elements.
- [X] T012 [P] Write `FD/evidence/pr-notes.md`: the summary, the Principle VI approval (2026-12-11, items 1–3), a warning that Confirm closes orders, and the Testing section (S1–S4, V1–V12, DB diff).
- [X] T013 Restart the Gateway (**ask the user first**), using `gwcmd.sh -r` in `training-kanoa-mes-yp_kanoa_1`. Check StatusPing RUNNING, and check the logs for errors from `kanoaScripts.receiving` and receiveMaterial.
- [X] T014 The user runs quickstart V1–V12 in Perspective. Then take the DB after-snapshot into `FD/evidence/after.md`, diff it against `before.md`, and record the results in `FD/evidence/quickstart-results.md`. Only Transfer events and the status changes of the tested orders may be added.
- [X] T015 Mark the tasks `[X]` and add "Implementation notes" (deviations, open items) to `FD/tasks.md`.

## Dependencies

- T001 → T003 → T007 → T009 → T010 → T011 → T013 → T014 → T015
- T001 → T004 → T005 → T006 → T008 → T009 (all `RMVIEW` edits are sequential: same file)
- T002 can run in parallel with T001 to T012, and must finish before T014.
- T011 and T012 can run in parallel after T010.
- US1 (T004–T006) is independent of `RCV` and can be checked first. US2 depends on T003 and US1. US3 depends on US2.

## Parallel examples

- T002 (DB snapshot) alongside T003 and T004.
- Script work in `RCV` (T003, T007) alongside view work in `RMVIEW` (T004–T006), because they are different files.
- T011 alongside T012.

## Implementation strategy

1. **MVP = US1** (T004–T006): the Confirm show/hide rules, checked with V1–V5. No data is written.
2. **US2** (T003, T007–T009): the real action. Test on 0001 with throw-away lots before Rcv01, because closing can't be undone from the UI.
3. **US3** (T010): a robustness review, then forced-failure tests V10–V11.
4. **Verify** (T011–T014) with DB diffs. The user's Perspective run is needed for T014.

## Implementation notes

- **T013** (2026-12-11 15:09 UTC): the Gateway was restarted with `gwcmd.sh -r` and StatusPing shows RUNNING. There are no log entries from `kanoaScripts.receiving` or receiveMaterial. The other log lines all come from shutdown or startup and appear on every restart: a vendor tree-selector `setPath` AttributeError (36 times in the last 48 h), "Gateway Context not available" from `checkAssetSchedule`, and resource-collection CREATE conflicts.
- **Deviation (T009)**: the handler does not write `custom.result`, because its existing onChange would show the old single-lot toast. Failures use the existing `custom.errorMessage` onChange toast. See `evidence/static-checks.md`.
- **T014**: the user ran part of the quickstart ("in general looks fine"). The DB and log confirm the main flow on Rcv01: 7 lots moved to TK103, the order Closed, in 1.3 s. V10–V12 (failure, retry, double click) were not run; see `evidence/quickstart-results.md`.
- **Open items**: runtime checks of V10–V12; any small issues the user tracks separately. Rcv01 is now Closed. To test again, reopen it in the Kanoa order editor or use 0001.
