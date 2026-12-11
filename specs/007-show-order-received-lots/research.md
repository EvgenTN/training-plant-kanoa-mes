# Research: Show Previously Received Lots for the Order

Sources: the copied `kanoaCustomCore/components/lotOperationEditor` (LOE) and `components/outputLotEventEditor` (OLE), the KanoaMES 1.15.11 API documentation (`OpsLotModule.properties` inside `KanoaMES_1.15.11.modl`), and read-only queries on the local `kanoa` database.

## R1. How lots, events and orders relate

- **Finding**: A Kanoa *lot operation event* (`mes.lotOperationEvent`) is one operation (Receive, id 3), performed at one asset at one time. A *lot event* (`mes.lotEvent`) is one lot's input or output in that event. It carries `lotOperationEventId` and an optional `workOrderId`.
  - Each save of the LOE creates or updates **one** lot operation event.
  - Rcv01 (workOrderId 2) has 7 output lot events in 6 lot operation events (1, 1002, 1003 ×2, 1004, 1005, 1006).
  - The lot events for RCV00005 and RCV00007 have `workOrderId` NULL.
- **Consequence**: "The order's lots" means the lot events where `workOrderId` = the order, the operation is Receive, and `itemSourceName` is `output`. These lot events span several lot operation events.

## R2. Loading the order's lots

- **Decision**: `system.kanoa.lot.getLotEvents({'workOrderId': id, 'lotOperationName': <locked op>, 'itemSourceName': 'output'})`. All three keys are documented filters. The result is sorted by `tStamp` descending (FR-005).
- **Union with the current event**: the rows of the current lot operation event (`getLotEvents({'lotOperationEventId': current, 'itemSourceName': 'output'})`) are merged in and de-duplicated by `lotEventId`. A lot saved in this visit with its Order # cleared would otherwise disappear from the table right after saving.
- **Alternatives considered**:
  - Query by `workOrderName`: rejected, because the id is exact while names are user-editable.
  - Direct SQL on `mes.vwLotEvent`: rejected under Principle IV, since a documented API exists.

## R3. Why saving must change (the "session" problem)

- **Finding**: `saveLotOperation` calls `executeLotOperation(lotOperationEventInfo, inputLotEvents.data, outputLotEvents.data, userId)`. According to the API documentation, this "creates or updates a lot operation event with input and output lot events". The list it passes is the event's lot list. If the table held every lot of the order, the earlier lots would be sent as outputs of the **current** event. They would be moved or duplicated, and would lose their original time and location (spec FR-006a and FR-006b).
- **Decision**: In order mode, `saveLotOperation` sends only the rows that belong to the current event: `lotOperationEventId == current event id`, or `lotEventId is None` for new rows. With no current event yet, that is only the new row, which creates a new event exactly as today. Inputs are unchanged.

## R4. Editing and deleting any lot of the order

- **Delete**: `btnDeleteLotEvent` already calls `system.kanoa.lot.deleteLotEvent(lotEventId, userId)` directly and then refreshes. That works for a lot in any event, so no change is needed (FR-006).
- **Edit (decision)**:
  - `btnEditLotEvent` passes the **selected row's own** `lotOperationEventId` to the OLE, instead of the current event's id.
  - In `sendOutputLotEvent`, an edited row whose `lotOperationEventId` (looked up from the table row by `lotEventId`) differs from the current event is saved with `system.kanoa.lot.updateLotEvent(lotEventInfo, userId)`. That is a documented, per-lot-event update in place, so the row keeps its own `lotOperationEventId`, `tStamp` and `assetId` unless the operator changed them (FR-006a).
  - Edits to current-event rows keep today's `executeLotOperation` path.
  - The OLE save handshake (`outputLotEventSaved`) is used for both paths.
- **Required keys for `updateLotEvent`**: `assetId`, `itemSourceId`, `lotEventId`, `lotEventQty`, `lotId`, `lotOperationEventId`, `lotStateId`, `tStamp`; optionally `workOrderId`, `assetTransportId`, `comment`, `lotStateReasonId`, `shiftId`.
  - These are built from the OLE's `lotEventInfo`, with the original table row as a fallback.
  - `workOrderId` is kept from the row. If the operator changed Order #, it is resolved from `workOrderName` with `system.kanoa.order.getProductionOrders({'workOrderName': ...})`. A blank Order # clears it.
  - *Implementation check*: confirm against the live OLE payload which of these keys are present (T-task).
- **Alternatives considered**:
  - Re-running `executeLotOperation` on the earlier event with its full reloaded lot list: rejected. It rewrites every lot in that event and gives no clear guarantee about lots missing from the list, which is riskier than a single-row update.
  - Loading the earlier event into the editor: rejected, because the editor would switch "At" and time, which is confusing and changes FR-007 behavior.

## R5. Where the order comes from

- **Decision**: Add a new LOE input param `workOrderId` (default `null`). `training/receiveMaterial` binds it to `view.custom.order.workOrderId`, which is already set by feature 003/004.
- **Backward compatibility**: when the param is `null`, the LOE loads lots by the current event only and saves exactly as today (FR-009).

## R6. Refresh and order change

- `outputLotEvents.data` is an expr-struct binding. Adding `{view.params.workOrderId}` to its struct makes it re-run when the order changes (FR-008), as well as after every `refreshBinding` already called on save and delete (FR-003).

## R7. Native-first evaluation (Principle VI)

| Need | Native asset | Result |
|------|--------------|--------|
| List the order's received lots | `getLotEvents` with `workOrderId`, `lotOperationName` and `itemSourceName` | Used as is |
| Delete any lot | `deleteLotEvent` | Used as is; already used |
| Edit an earlier lot in place | `updateLotEvent` | Used as is |
| Add a new lot | `executeLotOperation` | Used as is, with a filtered list |
| A view that does all of this | `kanoaAPP` `kanoa/mes/lots/lotOperationEditor` | Event-scoped only, and must not be edited (Principle II) |

No new method or view is needed. The change extends the already approved project copy of LOE beyond its approved scope, so renewed approval is required (plan, Principle VI).
