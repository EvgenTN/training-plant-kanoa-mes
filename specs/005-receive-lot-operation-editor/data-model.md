# Data Model: Receive Lot Operation Editor

**Feature**: [spec.md](./spec.md) | **Research**: [research.md](./research.md)

This feature adds no tables or columns. It reads and writes existing KanoaMES records only through `system.kanoa.*` APIs. The model below covers the MES records involved and the view state the two editors hold.

## MES records (existing, read or written through Kanoa APIs)

| Entity | Key fields used | Read via | Written via | Notes |
|--------|-----------------|----------|-------------|-------|
| Lot Operation | `lotOperationId`, `lotOperationName`, `enabled`, `allowInputLots`, `allowOutputLots` | `system.kanoa.lot.getLotOperations({'lotOperationName': 'Receive', 'enabled': True})` | — | It must exist and be enabled, with `allowOutputLots = true`. Looked up by name (business key). |
| Lot Operation Asset Link | `lotOperationId`, `assetPath` | `system.kanoa.lot.getLotOperationAssetLinks` | — | Limits the "At" selector to assets linked to Receive. |
| Lot Operation Event | `lotOperationEventId`, `lotOperationId`, `assetId`, `tStamp` | `system.kanoa.lot.getLotsForLotOperationEvent` | `system.kanoa.lot.executeLotOperation` | Created by the first saved output lot. Reused by later lots in the same screen session. |
| Lot Event (output) | `lotEventId`, `lotId`, `lotName`, `itemId`, `itemUnitId`, `lotEventQty`, `lotStateId`, `assetId`, `tStamp`, `workOrderId`, `workOrderName`, `comment` | `system.kanoa.lot.getLotEvents({..., 'itemSourceName': 'output'})` | `executeLotOperation` (with the output list) | One per lot added through +. |
| Lot | `lotId`, `lotName`, `itemId`, `itemUnitId` | `getLotActivity` | `system.kanoa.lot.addLot` (serial path only) | Created when a serialization is selected. |
| Serial Number | `serialId`, `serialName`, `prefix`, `serialValue`, `zfill`, `suffix`, `enabled` | `system.kanoa.serial.getSerialNumbers({'serialName': 'RCV', 'enabled': True})` | `system.kanoa.serial.getNextSerialNumber` (at save only) | Optional. If absent, serialization is empty. |
| Production Order | `workOrderId`, `workOrderName` | `system.kanoa.order.getProductionOrders({'workOrderName': ...})` | — | `workOrderName` is the "Order Number" shown on Receive Material. |

### Validation rules

- **Operation**: `lotOperationId` comes only from the name lookup when `lotOperationName` is set. The operator cannot change it (FR-001, FR-002).
- **Adding a lot requires**: a resolved operation, an "At" asset (R3), and `canCreate` permission (FR-015).
- **Serialization default**: applies only when `lotEventId` is null (new lot) and an enabled serial with the given name exists. Otherwise it is null and no error is shown (FR-009).
- **Order number default**: applies only for a new lot when `workOrderName` is empty. A null or blank `orderNumber` leaves it empty (FR-011).
- **Prefilled values**: stay editable (FR-013).
- **Idempotency**: Save is disabled while a save is in flight (`saving`), and the serial is consumed once per accepted save (FR-008).

## View state

### `components/lotOperationEditor`

| Property | Kind | Change |
|----------|------|--------|
| `params.value` `{lotId, lotOperationEventId, lotOperationId}` | input param | unchanged. The editor writes `lotOperationEventId` after a save. |
| `params.lotOperationName` | **new** input param, default `""` | Locks the operation by name when not empty. |
| `params.serialName` | **new** input param, default `""` | Forwarded to the output editor. |
| `params.orderNumber` | **new** input param, default `null` | Forwarded as `workOrderName`. |
| `custom.lotOperationEventInfo` | binding transform | injects the locked `lotOperationId` when null (R1) |
| `custom.display` | binding transform | when locked: Output Lots visible without the asset condition (R3) |
| `ddLotOperation` | component | `enabled = false` and no clear icon when locked; placeholder shows "not configured" (R1, R2) |
| Output Lots `btnAddLotEvent` | component | enabled requires an asset; opens `components/outputLotEventEditor` with the extra params (R3, R4) |
| Output Lots `btnEditLotEvent` | component | opens `components/outputLotEventEditor` (R4) |
| `root` `saveLotOperation()` | custom method | returns `(ok, msg)` (R8) |
| `root` handler `sendOutputLotEvent` | message handler | replies `outputLotEventSaved` (R8) |

### `components/outputLotEventEditor`

| Property | Kind | Change |
|----------|------|--------|
| `params.value` | input param | adds optional `serialName`, `workOrderName` |
| `custom.lotEventInfo` | binding transform | new lot: default `workOrderName`; lot name preview for the RCV default (R6, R7) |
| `custom.saving` | **new** custom prop, default `false` | disables Save while a save is in flight (R8) |
| `ddSerialization.props.value` | binding | defaults to the RCV `serialId` for new lots (R6) |
| `btnSave` | component | sets `saving`, no longer closes the popup itself (R8) |
| `root` handler `outputLotEventSaved` | **new** message handler | closes on success, re-enables on failure (R8) |

### `training/receiveMaterial`

| Property | Change |
|----------|--------|
| Embedded view `props.params` | `value` (nulls), `lotOperationName: "Receive"`, `serialName: "RCV"`, `orderNumber` ← `{view.custom.order.orderNumber}` (R9) |

## State transitions (one receipt session)

```text
[Opened] -- Receive resolved --> [Receive locked, no asset]
   |                                  | operator picks "At" asset
   | Receive missing                  v
   v                         [Ready to add]  (+ enabled)
[Not configured]                      | + → output editor (defaults applied)
 (+ hidden)                           v
                             [Saving]  (Save disabled)
                              |  ok                   | failure
                              v                       v
              [Event saved: lotOperationEventId set]  [Editor open, values kept]
               table refreshed, popup closed           (retry Save)
                              | + again → new lot under same event
```
