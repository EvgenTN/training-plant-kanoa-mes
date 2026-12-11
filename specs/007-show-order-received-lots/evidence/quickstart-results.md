# Quickstart results: feature 007 (2026-12-11)

## Perspective (V1–V10)

The user ran the scenarios in Perspective and reported: "in general it works". Small bugs and improvements they noticed will be handled separately, outside this feature.

## Database diff (before.md → after.md)

| lotEventId | Lot | Change | Scenario |
|---|---|---|---|
| 10003 | RCV00009 | qty 7 → 19 | V5 (edit an earlier lot) |
| 10004 | RCV00010 | deleted | V6 (delete an earlier lot) |
| 10007 | RCV00013 | qty 4 → 6 | extra edit of an earlier lot |
| 10008 | RCV00014 | new, ev1007, qty 20, Rcv01 | V4 (add a lot) |

Unchanged:
- Every remaining lot event keeps its lotOperationEventId, tStamp and assetPath. Earlier lots were not moved into the new event (FR-006b).
- Lot events 2 and 3 (no order) are unchanged.
- lotOperationEvents 1–1006 are unchanged; only 1007 is new.

No lot without an order (V10) is in the after-snapshot. Either V10 was not run, or its lot was deleted afterwards.

Result: **PASS**. Only the intended rows changed.
