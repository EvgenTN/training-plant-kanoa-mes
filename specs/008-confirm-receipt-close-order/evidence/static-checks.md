# Static checks: 008 (2026-12-11)

| # | Check | Result |
|---|---|---|
| S1 | JSON parse and `ignjson` round-trip of `receiveMaterial/view.json` (format unchanged: ensure_ascii False, no trailing newline) | PASS |
| S2a | Jython 2.7.4 (Gateway jar) compile of `receiving/code.py` | PASS |
| S2b | Jython 2.7.4 compile of the 5 changed view scripts: the `orderLotCount` transform, `btnSubmit` onActionPerformed, the `props.enabled` transform, the `confirmReceiveOrder` and `lotUpdate` handlers | PASS (CPython check also 5/5) |
| S3 | `git diff --stat` on `kanoaAPP` and `views/components` (LOE, OLE) | empty: PASS |
| S4 | Structural diff against `baseline008`: only `custom.orderLotCount` (value and binding), `btnSubmit` (display binding, enabled binding, click script), the `confirmReceiveOrder` handler body and the new `lotUpdate` handler | PASS: only C3 elements |

## T010 review (US3)

- PARTIAL_TRANSFER returns before the close step, so the order is never closed while a lot is outside the tank.
- On a rerun, lots whose only positive location is the tank go to `alreadyInTank` and are not transferred again.
- CLOSE_FAILED: the lots stay in the tank. A rerun finds them all in the tank and only performs the close.
- The page navigates only on SUCCESS. Every other status sets `custom.errorMessage`, and the existing onChange shows an error toast, plus a detail popup for "supervisor" or "reconcile" messages. The page stays open.
- Gap fixed: the success text now says "(N already there)", so a retry after a partial failure doesn't read as "0 lot(s) moved".

## Deviation from T009

The handler does **not** write `custom.result`. That property has a pre-existing onChange that builds the old single-lot receipt toast (lot, truck), which would show a wrong text. The handler shows its own success toast. Failures reuse the existing `custom.errorMessage` onChange toast instead of a second toast, which avoids duplicates.
