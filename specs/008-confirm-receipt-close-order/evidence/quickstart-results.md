# Quickstart results: feature 008 (2026-12-11)

## Perspective run

The user ran a subset of V1–V12 and reported: "in general looks fine". Not every scenario was run. The scenarios not confirmed are listed under **Not verified**.

## Evidence from the database and Gateway log (before.md → after.md)

A single Confirm on **Rcv01** at 15:11:53 UTC, tank **TK103** (assetId 6), userId 4:

| Check | Result |
|---|---|
| Log | 1 × `Confirm start … lots=7`, 7 × `Confirm transfer … status=SUCCESS`, 1 × `Confirm outcome … moved=7 … status=SUCCESS` |
| Transfers | 7 new Transfer lot operation events (1008–1014) at TK103; before: 0 |
| Lot locations | All 7 lots (209 kg in total) now have their full quantity at `Bulk Storage\TK103` and 0 at `Receiving\TRUCK01`; quantities unchanged per lot |
| Receive events | The 7 Receive output events are unchanged (the count logic is unaffected) |
| Order status | Rcv01: Scheduled → **Closed**. 0001 unchanged (Scheduled) |
| Duration | Confirm start → outcome in 1.3 s for 7 lots (SC-004: < 10 s) |
| Duplicates | Exactly one run; one transfer per lot (SC-006 for this run) |

This covers V6 and V7 (and, implicitly, V5: Confirm needed a tank). SC-002 and SC-003 hold for Rcv01.

## Not verified

- V1–V4 (show/hide on 0001 while adding and deleting lots), V8 (schedule no longer lists Rcv01), V9 (Actual Qty): reported as "looks fine" in general, not individually confirmed.
- V10–V11 (forced partial failure and retry) and V12 (double click): **not run**. The failure and retry logic was only reviewed statically (`static-checks.md`, T010).

Result: **PASS for the main flow**. The failure paths remain unverified at runtime.
