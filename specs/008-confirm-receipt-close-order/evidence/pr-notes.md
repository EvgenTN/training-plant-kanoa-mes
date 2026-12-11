# PR notes: Confirm receipt, transfer the order's lots and close the order

## Summary
- On Receive Material, **Confirm** is shown only when the order has ≥1 received lot and a Destination Tank is selected. The page counts the order's Receive lots and recounts on the lot editor's `lotUpdate` message.
- One click (no dialog) calls the new `kanoaScripts.custom.ops.receiving.confirmOrderReceipt(workOrderId, tankAssetId, authUser)`. It:
  - checks the order (Scheduled or In Progress) and the tank;
  - transfers every lot of the order from its current location to the tank at full quantity, through the existing verified `_performTransfer` (native `executeLotOperation`, Transfer);
  - sets the order to **Closed** (`updateProductionOrderField`, as in kanoaAPP), only if every lot is in the tank.
  On success: a toast, then navigate to `/` (Home).
- **Failures**: the order stays open, a toast names the lots not moved, and the page stays open. A rerun moves only the lots that remain. Runs are serialized per order, so a double click or two screens act once.
- `_performTransfer` gained an optional `sourceBasePath` (default = the Receiving area), so existing callers are unchanged.
- Unchanged: Actual Qty (clarification Q2 = D), the lot editor, the lot popup, `kanoaAPP`, `receiveOrder`, `retryTransfer`.
- **Constitution VI**: approval granted on 2026-12-11 for items 1–3 in plan.md (new method, helper argument, Receive Material changes).
- ⚠️ **Confirm closes orders.** Reopening is done in the native Kanoa order editor.

## Testing
- Static: `evidence/static-checks.md` (S1–S4 pass; Jython 2.7.4 compile of the module and 5 view scripts).
- Gateway: quickstart V1–V12. See `evidence/quickstart-results.md`; DB before/after in `evidence/before.md` and `evidence/after.md`.
