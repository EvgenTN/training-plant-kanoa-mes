# Research: Confirm Receipt, Transfer Lots and Close the Order (008)

All references are to code on `main` at `4e5853d` (feature 007 merged).

## R1. How Receive Material knows "at least one lot in Output Lots"

- **Decision**: Receive Material (RM) gets a new view custom property `orderLotCount`. It is a binding on `view.custom.order.workOrderId` with a script transform that counts `system.kanoa.lot.getLotEvents({'workOrderId', 'lotOperationName': 'Receive', 'itemSourceName': 'output'})`. A new RM page-scope message handler `lotUpdate` calls `self.view.refreshBinding('custom.orderLotCount')`.
- **Rationale**: The lot editor (LOE) already sends `lotUpdate` (page scope) after every save, edit and delete (5 call sites). It uses the same query as LOE's order rows (feature 007), so the count matches what the table lists for the order. LOE stays unchanged.
- **Alternatives**: (a) A new LOE output param with the row count. This changes LOE again and needs renewed approval for the copy, so it was rejected. (b) Polling. This is slower and wasteful, so it was rejected.
- **Consequence**: lots saved with Order # cleared (007 V10) show in the table during the visit but are not counted. This matches FR-005, because they are not moved either.

## R2. Which lots are moved, from where, and how much

- **Decision**: The order's lots are the distinct `lotId`s of its Receive output lot events (the same set as R1). For each lot, `system.kanoa.lot.getLotActivity({'lotId', 'hasQty': True})` gives its positive quantity per location.
  - A row at the destination tank is skipped (FR-005).
  - Every other positive row is transferred at its full quantity to the tank.
- **Source eligibility**: any enabled Storage Location under `Training Plant\`. This is wider than the existing truck-only check, because the spec says "from wherever it is".
- **Failure, not skip**: a lot with no positive quantity anywhere cannot be put in the tank. It is reported as not moved and blocks closing (spec, Edge Cases). The same applies to a location where the lot has several positive rows (different lot states): the existing helper requires exactly one row, so the lot is reported.

## R3. How a transfer is recorded

- **Decision**: Reuse the existing `_performTransfer` / `_performTransferLocked` in `KANOA_SCRIPTS/.../custom/ops/receiving/code.py`. It wraps the native `system.kanoa.lot.executeLotOperation` with the `Transfer` operation (input at source, output at tank), takes a lot lock, and checks the outcome by re-reading the activity.
- **Change**: a new optional argument `sourceBasePath='Training Plant\\Receiving'`. The default keeps today's behaviour for `receiveOrder` and `retryTransfer`. Confirm passes `'Training Plant'`.
- **Alternatives**: one `executeLotOperation` with all lots as inputs and outputs. That is one event and possibly atomic, but it is new, unverified code with no per-lot outcome, and US3 needs per-lot results. Rejected.

## R4. Closing the order

- **Decision**:
  1. Look up the status ID with `system.kanoa.order.getProductionOrderStates({'workOrderStatusName': 'Closed'})`. The current DB has ID 1, reserved by the system.
  2. Call `system.kanoa.order.updateProductionOrderField(workOrderId, 'workOrderStatusId', closedId, userId)`. This is exactly how kanoaAPP's order screens change status.
  3. Re-read the order to confirm.
- **Eligibility**: the order must be `Scheduled` or `In Progress`, the same as `receiveOrder` and the schedule's filter. Once Closed, the order leaves the schedule (SC-003).

## R5. Server-side entry point (Principle VI)

- **Decision**: one new public function in the existing approved receiving module:
  `confirmOrderReceipt(workOrderId, tankAssetId, authUser)`.
  - It runs under the order lock (`_acquireOrderLock`) and validates the order, tank, user and configuration.
  - It transfers the lots (R2/R3), and closes the order only if every lot is now in the tank (R4).
  - It returns the module's standard `makeResult` dict.
- **Rationale**:
  - The business rules belong in `KANOA_SCRIPTS` (Principle II/VI): "inline scripts MUST NOT hold reusable business logic".
  - The order lock gives FR-011 (double click or two sessions). A second caller finds the order Closed and gets `ALREADY_CLOSED`.
  - Rerunning after a partial failure only moves the lots still outside the tank (FR-009). This is idempotent by design.
- **Needs approval**: this is a new method, and `_performTransfer` is extended. See plan.md, Constitution Check VI.

## R6. Page behaviour

- **Decision**:
  - `btnSubmit` gets a `position.display` binding: `orderLotCount > 0 and tankAssetId is not None`.
  - Its `props.enabled` binding is simplified to `not submitting`. The old received-vs-target rule is removed (Q2 = D).
  - Its click sends the existing page message `confirmReceiveOrder` directly, with no popup (Q1 = B).
  - The existing handler keeps its session/view lock and `submitting` flag, and now calls `confirmOrderReceipt(workOrderId, tankAssetId, user)`.
- **On SUCCESS**: show a Kanoa toast ("N lots moved to TK…, order Rcv01 closed") and then `system.perspective.navigate('/')`. In the running project `kanoaCustom`, `/` is the Kanoa dashboard (Home).
- **On anything else**: show a Kanoa warning toast with the result message, which lists the lots not moved, and stay on the page. `custom.errorMessage` is also set, but no component on the page displays it today, so the toast is the visible channel. This is the same pattern LOE uses for errors.
- **Unchanged**: the Actual Qty field (Q2 = D). `receiveOrder` stays in the module because Pending Transfers and other code use the same helpers. It is no longer called from this page.

## R7. Logging

Following the existing pattern: `getLogger()` (`kanoaScripts.receiving`) logs:
- confirm start (workOrderId, tank, user, lot count);
- each transfer outcome;
- the close outcome.

Errors include the IDs and the cause (Principle V).
