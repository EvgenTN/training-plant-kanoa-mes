# PR notes: Show previously received lots for the order

## Summary
- On Receive Material, Output Lots now lists **every lot received for the order** across visits (Receive output lot events with `workOrderId` = the order), newest first, plus the lots of the current visit.
- Any listed lot can be edited or deleted.
  - Lots from earlier visits are updated in place with `system.kanoa.lot.updateLotEvent`, so they keep their own lot operation event, time and location.
  - Delete already uses `deleteLotEvent`.
- Saves (`executeLotOperation`) now send only the current event's rows and new rows, so earlier lots are never moved or duplicated.
- The new LOE param `workOrderId` (bound by `receiveMaterial`) turns this on. When it is empty, the LOE behaves as before.
- **Constitution VI**: renewed approval for extending the project copy `components/lotOperationEditor` was granted on 2026-12-11 (scope: contracts C1–C3). No new component or method is added, and only native `system.kanoa.*` APIs are used. `kanoaAPP` and `components/outputLotEventEditor` are untouched.
- **Known limitation**: the item and unit of an earlier lot cannot be changed from this screen (they belong to the lot, and `updateLotEvent` has no key for them). The save is refused with a warning, and the popup stays open.

## Testing
- Static: `evidence/static-checks.md` (S1–S4 pass; Jython 2.7.4 compile 4/4).
- Gateway: quickstart V1–V10. See `evidence/quickstart-results.md`. The database before/after snapshots are in `evidence/before.md` and `evidence/after.md`.
