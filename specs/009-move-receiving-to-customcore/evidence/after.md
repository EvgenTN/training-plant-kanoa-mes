# After the move: 009 (2026-12-14)

Source: Gateway log of `training-kanoa-mes-yp_kanoa_1` after the 10:45 restart. The user did not send a written report for each scenario. This file records only what the log proves.

## Confirm receipt through the moved module (P6), `kanoaCustom` session

```
12:42:55.728 [c.o.receiving] Confirm start workOrderId=3 tankAssetId=4 lots=1 userId=4
12:42:55.798 [c.o.receiving] Transfer start lotId=1009 truckAssetId=7 tankAssetId=4 qtyKg=10.0
12:42:55.885 [c.o.receiving] Confirm transfer workOrderId=3 lotId=1009 fromAssetId=7 tankAssetId=4 qty=10.0 status=SUCCESS
12:42:55.916 [c.o.receiving] Confirm outcome workOrderId=3 tankAssetId=4 moved=1 alreadyInTank=0 status=SUCCESS
```

- The logger is `custom.ops.receiving` (Ignition abbreviates it to `c.o.receiving`). This proves the new path and the renamed logger are in use (FR-008).
- Reaching Confirm on Receive Material requires the Schedule (`getScheduledReceivingOrders`), Receive Material (`getReceivingOrder`, `getReceivingAssets`) and the lot count script to load. All of them now call `custom.ops.receiving`.
- No error since the restart mentions `receiving`, `custom.ops`, or an ImportError or AttributeError from the module.

## Errors seen after the restart that already existed before it

- `assetSelector` (`kanoaAPP` vendor view) `AttributeError: ... no attribute 'assetId'` at 11:07:37 in `kanoaCustom`. It appears 29 times before the restart, and the view does not call the receiving module.
- See `gateway-checks.md` for the `checkAssetSchedule` and heap errors.

## Not confirmed

These scenarios have no log or user report:
- P4: receive a new lot. No receive log entry after the restart; lot 1009 was received earlier.
- P5: pending transfers and retry.
- P7: receive on a closed order.
- P8: the leftover views.
- G2: the Designer Project Library.
- G3: `kanoaMES` Home.
