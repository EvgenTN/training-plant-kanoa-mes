# Data Model: Show Previously Received Lots for the Order

There are no schema changes. All reads and writes go through the KanoaMES APIs.

## Existing Kanoa entities used

| Entity | Key fields used | Notes |
|--------|-----------------|-------|
| Lot operation event (`mes.lotOperationEvent`) | `lotOperationEventId`, `lotOperationId` (Receive = 3), `assetId` ("At"), `tStamp` | One per editor save. An order spans many of them. |
| Lot event (`mes.lotEvent` / `vwLotEvent`) | `lotEventId`, `lotOperationEventId`, `lotId`, `lotName`, `itemSourceName` (`output`), `workOrderId`, `workOrderName`, `lotEventQty`, `itemUnitName`, `lotStateName`, `assetId`/`assetName`, `assetTransportName`, `tStamp` | A table row. It belongs to exactly one lot operation event. |
| Production order | `workOrderId`, `workOrderName` | Links the lot events through `lotEvent.workOrderId`. |

## Order's received lots (derived list shown in Output Lots)

```text
rows = getLotEvents(workOrderId = W, lotOperationName = <locked op>, itemSourceName = 'output')
     ∪ getLotEvents(lotOperationEventId = E_current, itemSourceName = 'output')   # E_current may be None → skipped
unique by lotEventId, sorted by tStamp desc
```

- When `W` is `null`, the list is the current-event rows only. This is the vendor behavior.

## Row classification (save routing)

| Row state | Condition | Save path |
|-----------|-----------|-----------|
| New | `lotEventId is None` | `executeLotOperation` for the current event, together with the current-event rows |
| Current event | `lotOperationEventId == E_current` | Same as today: `executeLotOperation` for the current event |
| Earlier | `lotOperationEventId != E_current` | Edit: `updateLotEvent`. Delete: `deleteLotEvent`. Never sent to `executeLotOperation`. |

## Invariants

- **Separate events**: an earlier row's `lotOperationEventId`, `tStamp` and `assetId` change only if the operator edits those fields (FR-006a).
- **No duplicates**: no save sends a row to an event it does not belong to (FR-006b, SC-004a).
- **Deletes are scoped**: deleting removes exactly one lot event (`deleteLotEvent(lotEventId)`).
