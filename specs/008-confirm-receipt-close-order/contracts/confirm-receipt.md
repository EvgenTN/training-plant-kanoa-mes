# Contracts: 008

## C1. `kanoaScripts.custom.ops.receiving.confirmOrderReceipt(workOrderId, tankAssetId, authUser)` (new)

- **Scope**: Gateway (called from a Perspective session script).
- **Args**: workOrderId (int), tankAssetId (int), authUser (the session's `props.auth.user`).
- **Returns**: `makeResult(status, message, data)`. `data` contains:
  - `workOrderId`, `orderNumber`, `tankAssetId`, `tankName`;
  - `moved`: list of {lotId, lotName, fromAssetId, fromName, quantity};
  - `alreadyInTank`: list of lotName;
  - `notMoved`: list of {lotId, lotName, reason};
  - `closed` (bool).
- **Behaviour**:
  1. Validate the input and the user.
  2. Take the order lock.
  3. Load the order. If it is not Scheduled or In Progress, return ALREADY_CLOSED (when Closed) or NOT_ELIGIBLE.
  4. Check that the tank is eligible (`Training Plant\Bulk Storage`, Storage Location, enabled).
  5. Load the transfer configuration.
  6. Load the order's lots (distinct lotId). If there are none, return VALIDATION_ERROR.
  7. For each lot, for each positive location ≠ tank: `_performTransfer(..., sourceBasePath='Training Plant')`. Collect the outcomes.
  8. If any lot is not moved, return PARTIAL_TRANSFER (no close).
  9. Close the order (R4). If that fails, return CLOSE_FAILED.
  10. Return SUCCESS.
- **Idempotency**: a rerun skips lots already in the tank. A rerun on a Closed order changes nothing.
- **Logging**: start, each transfer and the close, through `kanoaScripts.receiving`.

## C2. `_performTransfer` / `_performTransferLocked` (extended)

- **New optional last argument**: `sourceBasePath='Training Plant\\Receiving'`. It replaces the hard-coded truck area check.
- With the default, the behaviour is byte-for-byte unchanged for `receiveOrder` and `retryTransfer`.

## C3. Receive Material view (`kanoaCustomCore/.../views/training/receiveMaterial/view.json`)

- **New custom property** `orderLotCount`: a binding on `view.custom.order.workOrderId`; its transform counts the order's Receive output lot events (0 when there is no order or on error).
- **New root message handler** `lotUpdate` (page scope): refreshes `custom.orderLotCount`.
- **`flxCntActions/btnSubmit`**:
  - New `position.display` binding: `orderLotCount > 0 && tankAssetId != null`.
  - `props.enabled`: `!submitting`.
  - `onActionPerformed`: guard (submitting, order, tank), then `system.perspective.sendMessage('confirmReceiveOrder', {}, scope='page')`. No popup.
- **Handler `confirmReceiveOrder`**: keeps its lock and `submitting`/`loading` flags. It calls C1.
  - On SUCCESS: a Kanoa toast, then `system.perspective.navigate('/')`.
  - Otherwise: a Kanoa warning toast with `result.message`, plus `custom.errorMessage = result.message` and a refresh of `orderLotCount`. The page stays open.
- **Unchanged**: Actual Qty, the tank selector, Back, the header and the embedded LOE.

## C4. Not changed

`components/lotOperationEditor`, `components/outputLotEventEditor`, `kanoaAPP`, `receiveOrder`, `retryTransfer`, `getPendingTransfers`.
