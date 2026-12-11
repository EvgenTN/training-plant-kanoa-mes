# Tasks: Show Previously Received Lots for the Order

**Input**: Design documents from `/specs/007-show-order-received-lots/`

**Prerequisites**: plan.md (Principle VI approved 2026-12-11), spec.md, research.md, data-model.md, contracts/view-interfaces.md, quickstart.md

**Tests**: No automated tests were requested, and there is no Perspective harness. Verification uses the static checks S1–S4 and the Gateway scenarios V1–V10 with database before/after snapshots.

**Paths**:
- `LOE` = `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/components/lotOperationEditor/view.json`
- `RMVIEW` = `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/training/receiveMaterial/view.json`
- `OLE` = `.../views/components/outputLotEventEditor/view.json` (read-only for this feature)
- `FD` = `specs/007-show-order-received-lots`
- `TOOLS` = `/tmp/claude-1000/s/988902573600/scratchpad/tools` (`ignjson.py` round-trip serializer, `checkscripts.py`)

**Rules for every JSON edit**:
- Load and dump with `ignjson` (sorted keys, 2-space indent, Gson escapes `=`→`=`, `'`→`'`, `<`→`<`, `>`→`>`, `&`→`&`, no trailing newline).
- Use tabs in scripts.
- Never touch `kanoaAPP`.
- Both views already have uncommitted edits from features 005 and 006, which must be kept.

## Format: `[ID] [P?] [Story] Description`

## Phase 1: Setup

- [X] T001 Record the baseline in `FD/evidence/baseline.txt`:
  - the sha256 of `LOE`, `RMVIEW` and `OLE`;
  - `git status --short` for each;
  - copies of `LOE` and `RMVIEW` in `scratchpad/baseline007/`.

  Then confirm that `ignjson` round-trips `LOE` and `RMVIEW` byte-identically.
- [X] T002 [P] Take a read-only database snapshot into `FD/evidence/before.md`: every row of `mes.vwLotEvent` with `lotOperationName='Receive'` (lotEventId, lotOperationEventId, lotName, workOrderId, workOrderName, lotEventQty, assetPath, tStamp), plus `mes.lotOperationEvent` ids. The password comes from `.env` through `SQLCMDPASSWORD` and is never printed.

## Phase 2: Foundational (blocking)

- [X] T003 Check the OLE payload against what `updateLotEvent` needs (research R4).
  - Read the `OLE` `custom.lotEventInfo` transform and list the keys it returns for an **existing** lot event, against the required keys: `assetId`, `itemSourceId`, `lotEventId`, `lotEventQty`, `lotId`, `lotOperationEventId`, `lotStateId`, `tStamp`, and optionally `workOrderId`, `assetTransportId`, `comment`, `lotStateReasonId`, `shiftId`.
  - Also record how Order # (`workOrderName`) is carried.
  - Write the key map and any fallbacks needed into `FD/evidence/ole-payload.md`.
- [X] T004 Add the input param `workOrderId` (default `null`) to `LOE` `params`, with `propConfig["params.workOrderId"] = {"paramDirection": "input", "persistent": true}`, as in contract C1.

**Checkpoint**: The baseline and snapshot exist, the payload map is known, and the param exists. With the param left `null`, the LOE behaves the same as before.

## Phase 3: User Story 1 - See lots already received for this order (P1) 🎯 MVP

**Goal**: Output Lots lists every Receive output lot of the order, newest first. New lots appear next to them. Earlier lots are never moved or duplicated by a save.

**Independent Test**: quickstart V1–V4 and V10.

- [X] T005 [US1] In `LOE`, rewrite the binding `propConfig["custom.outputLotEvents.data"]`:
  - Add `"workOrderId": "{view.params.workOrderId}"` to the expr-struct `struct`, keeping `params`.
  - Replace the transform as follows:
    - `current = getLotEvents({'lotOperationEventId': value['params']['lotOperationEventId'] or -1, 'itemSourceName': 'output'})`, converted with `convertDatasetToJSON`.
    - If `value['workOrderId']` is set, also `order = getLotEvents({'workOrderId': int(value['workOrderId']), 'lotOperationName': self.params.lotOperationName or 'Receive', 'itemSourceName': 'output'})`.
    - Merge the two lists, unique by `lotEventId` (current rows win), and sort by `tStamp` descending, with `None` last.
    - If `workOrderId` is not set, return `current` unchanged, as today (FR-009).
- [X] T006 [US1] In `LOE`, in the custom method `saveLotOperation`, replace `outputLotEvents = self.view.custom.outputLotEvents.data` with this filter when `self.view.params.workOrderId` is set: keep the rows where `lotEventId is None` or `lotOperationEventId == lotOperationEventInfo['lotOperationEventId']`. Otherwise send the full list, as today (research R3, data-model "save routing"). Add a code comment explaining why.
- [X] T007 [US1] In `RMVIEW`, on the EmbeddedView whose `props.path == 'components/lotOperationEditor'`:
  - add `props.params.workOrderId: null`;
  - add the property binding `propConfig["props.params.workOrderId"]` → `view.custom.order.workOrderId` (`overlayOptOut: true`), next to the existing `orderNumber` binding (contract C3).

**Checkpoint**: The table lists the order's lots, and adding works without touching earlier lots (V1–V4).

## Phase 4: User Story 2 - Continue later: edit and delete any lot (P1)

**Goal**: Any listed lot, earlier or current, can be edited and deleted. An earlier lot keeps its own event, time and location.

**Independent Test**: quickstart V5–V8.

- [X] T008 [US2] In `LOE`, in `flxOutputLots/flxActions/btnEditLotEvent` `onActionPerformed`, take `lotOperationEventId` from the **selected row** (`selection.data[0]['lotOperationEventId']`). Fall back to `lotOperationEventInfo['lotOperationEventId']` when the row has none. Keep `lotOperationId` from `lotOperationEventInfo` (contract C2).
- [X] T009 [US2] In `LOE`, in the root message handler `sendOutputLotEvent`, add the earlier-lot branch before the existing append/replace logic.
  - It applies when `self.view.params.workOrderId` is set, `lotEventInfo['lotEventId']` is not None, and the table row with that `lotEventId` has a `lotOperationEventId` different from `self.view.custom.lotOperationEventInfo['lotOperationEventId']`. Then:
    - build the `updateLotEvent` dict from the payload, falling back to the row per `FD/evidence/ole-payload.md`;
    - keep the row's `lotOperationEventId`;
    - set `workOrderId` from the row, or, if `workOrderName` changed, resolve it with `system.kanoa.order.getProductionOrders({'workOrderName': name})` and `getFieldValue('workOrderId', ...)`, or `None` when blank;
    - call `system.kanoa.lot.updateLotEvent(info, userId)`.
  - On a message: show a warning toast and reply `outputLotEventSaved {'ok': False, 'message': msg}` (scope `page`).
  - On success: show a success toast, `refreshBinding('custom.outputLotEvents.data')`, `sendMessage('lotUpdate', {})`, reply `{'ok': True, 'message': ''}`, and `return`.
  - Everything else (a new lot, or a current-event row) stays on today's path.
- [X] T010 [US2] Confirm that `btnDeleteLotEvent` needs no change. It already calls `deleteLotEvent(lotEventId, userId)` and then refreshes, which works for any event. Note this in `FD/evidence/static-checks.md`.

**Checkpoint**: Edit and Delete work on earlier lots without side effects (V5–V8).

## Phase 5: Polish & Verification

- [X] T011 Run the static checks S1–S4 and record them in `FD/evidence/static-checks.md`:
  - JSON parse of `LOE` and `RMVIEW`;
  - a Jython 2.7.4 compile (Gateway jar `jython-ia-2.7.4.0.jar`, `-S`, `-Dpython.import.site=false`) of every changed transform, handler and method, wrapped in a function;
  - `git diff -- services/ignition/projects/kanoaAPP` is empty;
  - a structural diff against `scratchpad/baseline007` that shows only the elements listed in contracts C1–C3.
- [X] T012 Reload the Gateway project. **Ask the user before restarting.** Then check that StatusPing reports `RUNNING` and that there are no new log errors from the LOE or `receiveMaterial`.
- [X] T013 Run V1–V10 in Perspective. This needs the user. Then take the database after-snapshot into `FD/evidence/after.md` and diff it against `before.md`: only the intended lot events may differ (V4 new, V5 qty, V6 deleted). Record the results in `FD/evidence/quickstart-results.md`.
- [X] T014 [P] Write `FD/evidence/pr-notes.md`: a summary, the Principle VI renewed approval (2026-12-11, scope C1–C3), and the Testing section (S1–S4, V1–V10, DB diff).
- [X] T015 Mark the completed tasks `[X]` and add "Implementation notes" (deviations, open items) to `FD/tasks.md`.

## Dependencies & Execution Order

- T001 → T003 → T004 → T005 → T006 → T008 → T009 → T011 → T012 → T013 → T015
- T002 can run in parallel with T001 to T011, and must finish before T013.
- T007 (`RMVIEW`) can run in parallel with T005 to T009 (`LOE`).
- T010 and T014 can run at any point after T009.
- All `LOE` tasks (T004–T006, T008, T009) are sequential, because they edit the same file.

## Parallel Example

```text
In parallel: T002 (DB snapshot) | T007 (RMVIEW binding) | the sequential LOE chain T004→T005→T006→T008→T009
```

## Implementation Strategy

1. **MVP = US1** (T001–T007): earlier lots are visible, and adding is safe. This can be checked with V1–V4.
2. **US2** (T008–T010): editing earlier lots in place; Delete already works.
3. **Verify** (T011–T013) with database diffs, because V5–V6 change data.

## Implementation notes (2026-12-11)

- **T003 finding**: for an existing lot, the OLE edits location, transport and order by **path or name** (`assetPath`, `assetTransportPath`, `workOrderName`), while `updateLotEvent` needs ids. The earlier-lot branch resolves changed values with the documented filters `getAssets({'assetPath'})` and `getProductionOrders({'workOrderName'})`, and keeps the original ids when nothing changed. A changed lot name is resolved with `getLots({'lotName'})`, or created with `addLot`, which mirrors the serial branch. See `evidence/ole-payload.md`.
- **Deviation**: an earlier lot's **item and unit** cannot be changed. They are lot-level, and `updateLotEvent` has no key for them. The save is refused with a warning toast, and the popup stays open. Lots of the current visit keep today's behavior.
- `tStamp` coming back as epoch milliseconds is converted with `system.date.fromMillis` before `updateLotEvent`.
- **T012**: the Gateway was restarted at 10:57 UTC with `gwcmd.sh -r`, with the user's approval. StatusPing reports `RUNNING`, and there are no log errors from the changed scripts. The only LOE log entry is the `view.custom.assetInfo` onChange error, which predates this work (seen since 2026-12-10). The other warnings are normal shutdown and startup noise.
- **Done**: T013. The user validated V1–V10 in Perspective ("in general it works"). The DB diff in `evidence/quickstart-results.md` shows only the intended changes.
- **Deviations**: none from the contracts C1–C4.
- **Open items**: the user reported small bugs and improvements, to be tracked separately and not part of feature 007. The pre-existing `view.custom.assetInfo` onChange error in the lot editor is not caused by this feature.
