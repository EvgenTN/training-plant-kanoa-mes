# View Interface Contract: Output Lot Item Default

**Feature**: [spec.md](../spec.md) | **Plan**: [plan.md](../plan.md)

This contract describes the Perspective view inputs and state used by the Item default. It introduces no new page message and no new script API. All names are project-relative under `services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/`.

## 1. `training/receiveMaterial` → `components/lotOperationEditor`

| Direction | Name | Type | Required | Meaning |
|-----------|------|------|----------|---------|
| input param | `itemId` | integer or null | No | Identity of the item on the order currently shown. Bound from `view.custom.order.itemId`. |

Behaviour:

- The value is bound alongside the existing `orderNumber` and `workOrderId` params on the embedded view.
- When the order has no item, the value is null and the embedded editor behaves as today.
- No new order script field is introduced; `custom.order` already carries `itemId`.

## 2. `components/lotOperationEditor` → `components/outputLotEventEditor` popup

Opened by `btnAddLotEvent-1` with popup id `outputLotEditor`. The existing `params.value` keys stay the same; one optional key is added:

| Key in `params.value` | Source | Required | Notes |
|-----------------------|--------|----------|-------|
| `lotEventId` | literal `None` | Yes | Marks a new lot. |
| `lotOperationEventId` | `custom.lotOperationEventInfo.lotOperationEventId` | Yes | Existing behaviour. |
| `lotId` | existing expression | Yes | Existing behaviour. |
| `lotOperationId` | `custom.lotOperationEventInfo.lotOperationId` | Yes | Existing behaviour. |
| `assetId` | `custom.lotOperationEventInfo.assetId` | Yes | Existing location default. |
| `serialName` | `params.serialName` | No | Existing serial default. |
| `workOrderName` | `params.orderNumber` | No | Existing order default. |
| `itemId` | `params.itemId` | No | **New.** Order item identity for the Item default. |

`btnEditLotEvent-1` keeps its current popup params (`lotEventId`, `lotOperationEventId`, `lotId: None`, `lotOperationId`). It does **not** pass `itemId`.

## 3. `components/outputLotEventEditor` consumption

| Element | Contract |
|---------|----------|
| `custom.lotEventInfo` binding | Inside the existing `if lotEventInfo['lotEventId'] is None:` block, read `params.value.itemId` if present. When it is set, read `system.kanoa.item.getItems({'itemId': <id>, 'enabled': True})` as a row with `system.kanoa.utilities.convertDatasetRowToJSON(..., 0)`. If a row exists and its `itemPath` is allowed by `custom.lotItemLinks` when that list is non-empty, set `lotEventInfo.itemId` and `lotEventInfo.itemPath` from the row. Otherwise leave both unset. |
| Item label `lblItemPath` | Unchanged binding: formats `view.custom.lotEventInfo.itemPath` with `system.kanoa.utilities.formatPath(value, {})`. The prefilled path therefore appears immediately. |
| `evTreeSelector` | Add a binding of `props.params.values.path` to `view.custom.lotEventInfo.itemPath`; the selector supports path-driven preselection. Its data binding, options and `values.msgHandler` stay as they are. |
| `outputLotItemSelected` handler | Unchanged. Manual selection still sets `itemId`/`itemPath` (and clears them on empty selection), overriding the default. |
| `btnSave` / `root.saveLotOperation()` | Unchanged. Save still requires `itemId` plus the existing required fields, and consumes the serial only on a successful save. |

### Compatibility rules

- Missing, null or zero `itemId` is a no-op: no default is applied and no error is raised.
- A default is never applied when `lotEventId` is set (edit mode).
- No existing param, message, save payload or permission check changes.

## 4. Data contract for the item row

The lookup uses the repository-established `system.kanoa.item.getItems` result shape. Fields used by this feature:

| Field | Use |
|-------|-----|
| `itemId` | Stored in `custom.lotEventInfo.itemId`; sent with the saved lot. |
| `itemPath` | Stored in `custom.lotEventInfo.itemPath`; formatted in the label and used as the selector path. |
| `enabled` | Filter only; disabled items cannot be used as a default. |

`itemPath` is view state derived from the item master. The order summary does not need to carry it.

## 5. Message contract

No new page message is introduced. The existing messages remain:

| Message | Direction | Change |
|---------|-----------|--------|
| `sendOutputLotEvent` | popup → `lotOperationEditor` | none |
| `outputLotEventSaved` | `lotOperationEditor` → popup | none |
| `outputLotItemSelected` | tree selector → popup | none |

## 6. Export metadata

Each changed `view.json` has a sibling `resource.json`. Update `attributes.lastModificationSignature` and `attributes.lastModification` (timestamp and actor) to match the export. Keep `scope`, `version`, `restricted`, `overridable` and `files` unchanged.

## 7. Verification reference

See [quickstart.md](../quickstart.md) for scenarios V1–V10 that exercise this contract on the local Gateway.
