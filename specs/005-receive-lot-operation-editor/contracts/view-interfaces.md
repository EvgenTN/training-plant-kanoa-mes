# UI Contract: Lot Editor View Params and Messages

**Feature**: [../spec.md](../spec.md) | **Research**: [../research.md](../research.md)

These are the interfaces between `training/receiveMaterial`, `components/lotOperationEditor`, and `components/outputLotEventEditor`. Every new param is optional. With it omitted or empty, each component behaves exactly as it does today (FR-016).

## 1. `components/lotOperationEditor` input params

| Param | Type | Default | Meaning |
|-------|------|---------|---------|
| `value.lotId` | int \| null | null | unchanged |
| `value.lotOperationEventId` | int \| null | null | unchanged. The editor writes it after the first successful save. |
| `value.lotOperationId` | int \| null | null | unchanged; not used for locking |
| `lotOperationName` | string | `""` | **New.** If not empty, the operation is resolved by this name (enabled operations only), locked, and the dropdown is read-only. |
| `serialName` | string | `""` | **New.** Forwarded to the output editor as `value.serialName`. |
| `orderNumber` | string \| null | null | **New.** Forwarded to the output editor as `value.workOrderName`. |

The caller on Receive Material passes:

```json
{
  "value": {"lotId": null, "lotOperationEventId": null, "lotOperationId": null},
  "lotOperationName": "Receive",
  "serialName": "RCV",
  "orderNumber": "{view.custom.order.orderNumber}"
}
```

`orderNumber` is a property binding on the raw value, not the label text.

## 2. `components/outputLotEventEditor` input params (popup id `outputLotEditor`)

| Key in `value` | Type | Sent by + | Sent by Edit | Meaning |
|----------------|------|-----------|--------------|---------|
| `lotEventId` | int \| null | null | selected id | unchanged |
| `lotOperationEventId` | int \| null | current event | current event | unchanged |
| `lotOperationId` | int | locked Receive id | locked Receive id | unchanged |
| `lotId` | int \| null | first-lot rule (unchanged) | null | unchanged |
| `assetId` | int | "At" asset | — | unchanged; location default |
| `serialName` | string | from `serialName` param | — | **New.** Default serialization for new lots. |
| `workOrderName` | string \| null | from `orderNumber` param | — | **New.** Default order number for new lots. |

## 3. Page messages

| Message | Direction | Payload | Change |
|---------|-----------|---------|--------|
| `sendOutputLotEvent` | output editor → lot operation editor | `{outputLotEventInfo: dict, serialId: int \| null}` | unchanged |
| `outputLotEventSaved` | lot operation editor → output editor | `{ok: bool, message: string}` | **New.** On `ok`, the popup closes. Otherwise Save is re-enabled and the popup stays open. |
| `lotUpdate` | lot operation editor → page | `{}` | unchanged |
| `opAssetSelected`, `outputLotItemSelected`, `outputLotAssetSelected`, `assetTransportSelected` | selectors → editors | unchanged | unchanged |

## 4. Operator-visible behaviour

| Condition | Visible result |
|-----------|----------------|
| Receive resolved | Dropdown shows "Receive", disabled, with no clear icon. The Output Lots section is visible. |
| Receive not found | Dropdown placeholder reads "Receive operation is not configured". Output Lots is hidden. |
| No "At" asset | + is disabled, with the tooltip "Select a location in 'At' first". |
| + selected | The project output editor opens with: serialization RCV (if it exists) and the preview lot name, location = "At" asset, Order # = order number, qty 1, unit "units", state "Ok", date now. |
| Save ok | Success toast, popup closes, and the new lot is in the Output Lots table. |
| Save fails | Warning or error toast. The popup stays open with the values kept, and Save is enabled again. |
