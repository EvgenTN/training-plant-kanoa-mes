# Research: Receive Lot Operation Editor

**Feature**: [spec.md](./spec.md) | **Plan**: [plan.md](./plan.md) | **Date**: 2026-12-11

Each decision below comes from reading the two copied views and the receiving script as they are today:

- `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/components/lotOperationEditor/view.json`
- `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/components/outputLotEventEditor/view.json`
- `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/training/receiveMaterial/view.json`
- `services/ignition/projects/KANOA_SCRIPTS/ignition/script-python/kanoaScripts/custom/ops/receiving/code.py`

## How the editors work today (baseline)

| Area | Current behaviour |
|------|-------------------|
| Embedding | `receiveMaterial` embeds `components/lotOperationEditor` with **no params**. The editor's `params.value` defaults to `{lotId, lotOperationEventId, lotOperationId}` = null. |
| Working state | `view.custom.lotOperationEventInfo` is a **binding on `view.params.value`**: `getLotsForLotOperationEvent({'lotOperationEventId': id or -1})` row 0. With no event, it is a dict of nulls. Every change to `params.value` re-runs it and **replaces the whole dict**. |
| Operation dropdown | `ddLotOperation.props.value` is **bidirectionally bound** to `view.custom.lotOperationEventInfo.lotOperationId`. Options come from `getLotOperations({'enabled': True})`. |
| "At" asset | `evAssetSelector` writes `view.custom.assetInfo`. Its onChange (and the `opAssetSelected` handler) copies the dict and sets `assetId` and `assetPath`. Choices are limited to `getLotOperationAssetLinks(lotOperationId)`. |
| Section visibility | `view.custom.display` shows Output Lots only when `lotOperationId` **and** `assetId` are set, and the operation's `allowOutputLots` is true. |
| + (Output Lots) | Opens `kanoa/mes/lots/outputLotEventEditor` (the **vendor** view) with `{lotEventId: None, lotOperationEventId, lotId, lotOperationId, assetId}`. |
| Save path | Output editor Save → page message `sendOutputLotEvent {outputLotEventInfo, serialId}` → **closes the popup immediately**. The editor's handler optionally consumes the serial (`getNextSerialNumber` + `addLot`), appends to `outputLotEvents.data`, and calls `root.saveLotOperation()` → `system.kanoa.lot.executeLotOperation(...)`. That method sets `params.value.lotOperationEventId`, refreshes the bindings, and shows a toast. |
| Output editor defaults | `custom.lotEventInfo` is a binding on `params.value`: qty 1, unit "units", state "Ok", source "output". For new events, `assetId` comes from `params.value.assetId`. `ddSerialization.props.value` is forced to `None`. `txtWO` is bound to `lotEventInfo.workOrderName`, and its onChange resolves `workOrderId` through `getProductionOrders({'workOrderName'})`. |
| Receiving script | `ops.receiving.getReceivingConfiguration` already resolves `getLotOperations({'lotOperationName': 'Receive', 'enabled': True})` and `getSerialNumbers({'serialName': name})`. Both Kanoa APIs support filtering by name. The order number on the screen is the production order's `workOrderName`. |

## Decisions

### R1. How to lock the operation to Receive without breaking the add flow

- **Decision**: Resolve the operation by name **inside the existing `custom.lotOperationEventInfo` transform**. When the result's `lotOperationId` is null and the new `lotOperationName` param is set, fill in the id from `system.kanoa.lot.getLotOperations({'lotOperationName': name, 'enabled': True})`. Keep `ddLotOperation` and its bidirectional binding. Make it read-only with `props.enabled = false` and hide its clear icon while the param is set.
- **Rationale**: `lotOperationEventInfo` is rebuilt from scratch whenever `params.value` changes: after a save, after Clear, and when the event id is set. Any default written from outside the transform, such as an onChange, a startup script, or a dropdown default, is wiped on the next rebuild. Injecting the id in the transform keeps the operation as Receive after every rebuild. The add flow keeps reading `lotOperationEventInfo['lotOperationId']` exactly as it does after a manual selection (FR-017). Keeping the dropdown also means the display, `lotOperationAssetLinks`, and date bindings, which all listen to `lotOperationEventInfo`, need no change.
- **Alternatives considered**:
  - *Replace the dropdown with a label.* The label would show the text, but nothing would write `lotOperationId` any more, so the logic would still be needed somewhere. It also deletes the component the bindings were proven with. Rejected as riskier for no gain.
  - *Set the dropdown value from a startup script.* Lost on every rebuild of `lotOperationEventInfo`. This is the failure the user warned about. Rejected.
  - *Pass `lotOperationId` in `params.value` from Receive Material.* That needs the id, not the name, in the parent. The transform ignores `params.value.lotOperationId` anyway, because it reads from the event. Rejected.

### R2. Behaviour when the Receive operation is not configured (FR-003)

- **Decision**: When `lotOperationName` is set but the lookup returns nothing, `lotOperationId` stays null. The dropdown placeholder (bound) reads *"Receive operation is not configured"*. Output Lots stays hidden, because the display rule requires an operation.
- **Rationale**: This reuses the existing visibility rule. It needs no new component and gives one visible message.
- **Alternatives considered**: A separate warning label. It works, but it is an extra component for one sentence. Rejected.

### R3. Output Lots visible by default (FR-004)

- **Decision**: In the `custom.display` transform, when `lotOperationName` is set, ignore the `assetId` condition for **visibility**. The section is shown whenever the locked operation is resolved and that operation's `allowOutputLots` is true. The Output Lots **+** button is enabled only when `canCreate` is true **and** an "At" asset is chosen. While no asset is chosen, the button tooltip reads "Select a location in 'At' first".
- **Rationale**: The table and actions are visible immediately, as requested. Saving a lot operation event without an asset is what the original visibility rule guarded against. Requiring the asset before + keeps that guard and makes the location default always meaningful.
- **Alternatives considered**: Allow + without an asset. The Kanoa operation event would then be saved with no asset and likely rejected by `executeLotOperation`. Rejected.
- **Spec impact**: The edge case "no asset chosen → editor still opens" now reads "+ is unavailable until an asset is chosen". `spec.md` was updated to match.

### R4. Open the project's output lot editor (FR-005)

- **Decision**: Change the popup view path in the Output Lots **+** and **Edit** actions from `kanoa/mes/lots/outputLotEventEditor` to `components/outputLotEventEditor`. Keep the popup id `outputLotEditor`. The Input Lots actions keep the vendor input editor.
- **Rationale**: The project copy accepts the same `params.value` and sends the same `sendOutputLotEvent` message, so the save handshake is unchanged. Edit uses the same view so that existing lots open in the editor that now carries the receiving defaults.

### R5. Location default (FR-010)

- **Decision**: No new logic is needed. + already passes `assetId` from `lotOperationEventInfo.assetId`, which is the "At" selection. The output editor's `lotEventInfo` transform already copies it, together with its `assetPath`, for new events. Because of R3, an asset is always chosen when + is enabled.

### R6. RCV serialization default (FR-009)

- **Decision**:
  - The output lot editor gets an optional `params.value.serialName`, which the lot operation editor passes from its own `serialName` param ("RCV" from Receive Material).
  - `ddSerialization.props.value` becomes a property binding on `view.params.value`. For a new event, its transform returns the `serialId` of `getSerialNumbers({'serialName': name, 'enabled': True})` row 0, or `None`.
  - The existing onChange then loads `serialInfo` and writes the lot name preview, as a manual selection does.
  - To remove an ordering race, the `lotEventInfo` transform also writes the same preview `lotName` (`prefix + zfill(serialValue+1) + suffix`) when it defaults RCV. Two bindings listen to `params.value` and their order is not guaranteed. If the `lotEventInfo` rebuild ran after the onChange, it would reset `lotName` to `''`.
- **Rationale**: Name lookup uses the supported Kanoa filter that the receiving script already uses. The serial counter is still consumed only when the lot is saved (`getNextSerialNumber` in the save handler), so closing the editor without saving does not advance it (spec edge case). The lot name is always taken from the consumed serial at save time, so the preview cannot produce a wrong lot.
- **Alternatives considered**:
  - *Bind the default on `view.custom.lotEventInfo`.* It would re-fire on every field edit and override an operator's manual serialization choice. Rejected.
  - *Hard-code "RCV" in the output editor.* Ties a reusable component to one screen. Rejected in favour of a param.

### R7. Order number default (FR-011)

- **Decision**:
  - The lot operation editor gets a new **top-level** param `orderNumber`, kept separate from `params.value`. Receive Material binds it to `view.custom.order.orderNumber`, the raw value and not the label text, so the "—" placeholder is never passed.
  - The lot operation editor forwards it as `params.value.workOrderName` to the output editor.
  - The output editor's `lotEventInfo` transform sets `workOrderName` for new events when it is empty. The existing `txtWO` onChange then resolves `workOrderId` with `getProductionOrders({'workOrderName'})`, the same path as manual typing.
- **Rationale**: A separate param stops the order loading asynchronously from re-running the `lotOperationEventInfo` binding, which listens only to `params.value`. Otherwise the reload would clear the operator's "At" selection. The order number is the production order's `workOrderName` (see `ops.receiving._orderSummary`), so the existing lookup links the lot to the order.

### R8. Save failure keeps the editor open; no duplicate saves (FR-008)

- **Decision**:
  - The output editor's Save sets a local `custom.saving = true`, which disables Save, then sends `sendOutputLotEvent`. It **no longer closes the popup itself**.
  - The lot operation editor's handler calls `saveLotOperation()`, which now returns `(ok, msg)` instead of only showing a toast. The handler then sends the page message `outputLotEventSaved {ok, msg}`.
  - The output editor handles that message. On `ok`, it closes its popup. On failure, it sets `saving = false`, so the operator can correct and retry while the toast shows the reason.
  - A failed `addLot` after a serial was consumed also replies with `ok = false`.
- **Rationale**: This meets "failure keeps the editor open with the entered values" and "Save again does not duplicate". It keeps the existing message-based handshake and adds no new script module.
- **Alternatives considered**: Leave the current close-on-click behaviour. That fails FR-008. Rejected.
- **Known limitation**: If `executeLotOperation` fails after the serial was consumed, that serial number is skipped. This matches today's vendor behaviour, and the toast reports it.

### R9. Passing configuration from Receive Material

- **Decision**: `receiveMaterial`'s embedded view gets these `props.params`:
  - `value: {lotId: null, lotOperationEventId: null, lotOperationId: null}`, written to by the editor after the first save.
  - `lotOperationName: "Receive"`
  - `serialName: "RCV"`
  - `orderNumber` bound to `{view.custom.order.orderNumber}`
- **Rationale**: The names live on the screen that owns the business meaning. The components stay usable elsewhere: with the new params empty, they behave exactly as they do today (FR-016).
- **Risk**: Perspective re-pushes `props.params` keys that change in the parent. `params.value` is static in the parent, so the editor's write-back of `lotOperationEventId` is not overwritten. Only `orderNumber` changes, and it changes once at load. Quickstart step V7 checks this.

### R10. Verification approach

- **Decision**: Check that the JSON is valid (`python3 -m json.tool`) for the three changed `view.json` files. Run the manual Gateway scenarios in [quickstart.md](./quickstart.md) against the local stack, including a repeated save to check for duplicates. No automated Perspective test harness exists in the repository, so Principle V's manual-evidence path applies.
