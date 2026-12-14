# PR notes: 009 Move receiving scripts to kanoaCustomCore

## Summary

The Training Plant receiving module was in the shared `KANOA_SCRIPTS` project. It now lives in `kanoaCustomCore`, next to the screens that use it.

- **Module**: `kanoaScripts.custom.ops.receiving` (KANOA_SCRIPTS) → `custom.ops.receiving` (kanoaCustomCore), moved with `git mv`. Signatures, logic and messages are unchanged.
- **Callers**: 5 `kanoaCustomCore` views now use the new path: `training/receiveMaterial`, `training/pendingTransfers`, `training/receivingOrdersSchedule`, `training/receivingOrdersSchedule_ai_old` and `views/receivingOrdersSchedule`.
- **Logger**: `kanoaScripts.receiving` → `custom.ops.receiving`, in the module and in the `orderLotCount` script of `receiveMaterial`. **Update any Gateway log filters.**
- **Deleted**: the duplicate `kanoaMES` training views (`views/training/`, 6 views including `receiveMaterialSections/*`). `kanoaMES` does not inherit `kanoaCustomCore` and can no longer reach the module.
- **Moved**: the `welcomeWidget` override, `kanoaMES` → `kanoaCustomCore`.

## Constitution amendment 1.1.0 → 1.2.0 (needs maintainer approval)

- Principle II: new client-specific modules and views go in `kanoaCustomCore`. `KANOA_SCRIPTS` keeps reusable scripts and the vendor `kanoaScripts.custom.*` hook modules. `kanoaCustom` is listed as a runnable project.
- Principle VI and workflow step 3: approved custom code lives in `kanoaCustomCore` unless it customizes a vendor hook in `KANOA_SCRIPTS`.

## Operator-visible change

The **Receiving** link on the Home welcome widget moves from the `kanoaMES` session to the `kanoaCustom` session. `kanoaMES` Home now shows the vendor widget.

## Testing

- Static checks S1–S10: all pass. See `evidence/static-checks.md`.
- Gateway checks G1–G3 and Perspective scenarios P1–P8: see `evidence/gateway-checks.md` and `evidence/after.md`.
- The before-snapshot (T003) was skipped at the user's request. P2–P7 are compared with the expected behavior from features 001–008.
