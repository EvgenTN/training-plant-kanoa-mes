# Implementation Plan: Confirm Receipt, Transfer Lots and Close the Order

**Branch**: `008-confirm-receipt-close-order` | **Date**: 2026-12-11 | **Spec**: [spec.md](spec.md)
**Input**: Feature specification from `specs/008-confirm-receipt-close-order/spec.md`

## Summary

On Receive Material, the Confirm button appears only when the order has ≥1 lot and a Destination Tank is selected. One click (no dialog) does two things:

- It transfers every lot of the order, at its full current quantity, from its current location to the tank. Each move is a native Kanoa Transfer lot operation.
- It sets the order status to **Closed**, and then navigates Home.

If any lot fails, the order stays open and the operator stays on the page. A retry moves only the lots that remain. The server logic lives in one new function in the existing receiving module in `KANOA_SCRIPTS`, which reuses its order lock and verified transfer routine. The view change is limited to Receive Material.

## Technical Context

**Language/Version**: Jython 2.7 (Ignition 8.3.10), Perspective view JSON
**Primary Dependencies**: KanoaMES 1.15.11 `system.kanoa.lot` (getLotEvents, getLotActivity, executeLotOperation), `system.kanoa.order` (getProductionOrders, getProductionOrderStates, updateProductionOrderField), `system.kanoa.asset.getAssets`, `system.kanoa.toast`
**Storage**: SQL Server `kanoa`, only through Kanoa APIs; no schema change
**Testing**: static checks (JSON parse, Jython compile, diff guards) and manual Perspective scenarios with DB before/after snapshots (quickstart.md)
**Target Platform**: local Ignition Gateway (Podman), Perspective session in project `kanoaCustom` (inherits `kanoaCustomCore`)
**Project Type**: Ignition project resources (view + Gateway script module)
**Performance Goals**: Confirm → Home in < 10 s for ≤ 20 lots (SC-004)
**Constraints**: Kanoa-first (VI); no edits to kanoaAPP or the LOE/OLE components; idempotent and serialized per order
**Scale/Scope**: 1 view, 1 script module (1 new function, 1 extended helper)

## Constitution Check

| Principle | Status | Notes |
|---|---|---|
| I. Version-controlled state | ✅ | Only repo files change; the Gateway is restarted to load them. |
| II. Project boundaries | ✅ | Logic in `KANOA_SCRIPTS`; the view in `kanoaCustomCore`; `kanoaAPP` untouched. |
| III. Jython 2.7 | ✅ | Tabs, lowerCamelCase, docstrings with Args/Returns/Updated; compiled with the Gateway's Jython. |
| IV. API-first, idempotent | ✅ | Only `system.kanoa.*`. A rerun skips lots already in the tank and refuses Closed orders. The order lock serializes runs. |
| V. Verifiable, observable | ✅ | Quickstart S1–S4 and V1–V12 with DB diffs; named logger for start, each transfer and the close. |
| VI. Kanoa-first | ✅ Approved 2026-12-11 | See below. |

### Principle VI: native assets evaluated

| Need | Native asset evaluated | Sufficient? |
|---|---|---|
| Move lots to a tank | `executeLotOperation` with the `Transfer` operation; kanoaAPP lot operation editor | The API is used. The native editor moves lots one at a time by hand and can't do "all lots of an order in one click". |
| Close order | `updateProductionOrderField(... 'workOrderStatusId' ...)`; kanoaAPP order editor | The API is used, with the same call as kanoaAPP. The native editor is a separate screen, so it doesn't meet the one-click requirement. |
| Lot count for the button | LOE `lotUpdate` message + `getLotEvents` | Yes. No LOE change is needed. |
| Orchestration (validate → transfer each lot → close only if all moved; lock; result) | No native "complete receipt" API | **No.** This needs custom code. |

### Approval requested (before any code)

1. **New method** `kanoaScripts.custom.ops.receiving.confirmOrderReceipt(workOrderId, tankAssetId, authUser)` in the existing receiving module (`KANOA_SCRIPTS/ignition/script-python/kanoaScripts/custom/ops/receiving/code.py`). About 120 lines, delegating to `system.kanoa.*` and existing module helpers. Maintenance: reviewed with each KanoaMES upgrade together with the module's other functions.
2. **Extension of the approved helper** `_performTransfer` / `_performTransferLocked`: an optional `sourceBasePath` argument (default = today's truck area), so lots can be moved from any location under `Training Plant\`.
3. **Change to the project view** `training/receiveMaterial` (contract C3): a new custom property, a `lotUpdate` handler, and new Confirm visibility and click behaviour. The existing `confirmReceiveOrder` handler now calls (1).

**Approval status**: ✅ **Approved by the user on 2026-12-11** ("yes") for items 1–3 exactly as scoped above. Any change beyond this scope needs renewed approval.

## Project Structure

### Documentation (this feature)

```text
specs/008-confirm-receipt-close-order/
├── spec.md
├── plan.md              # this file
├── research.md          # R1–R7
├── data-model.md
├── quickstart.md        # S1–S4, V1–V12
├── contracts/confirm-receipt.md   # C1–C4
├── checklists/requirements.md
└── tasks.md             # /speckit-tasks
```

### Source Code (repository root)

```text
services/ignition/projects/
├── KANOA_SCRIPTS/ignition/script-python/kanoaScripts/custom/ops/receiving/code.py   # C1 new function, C2 helper arg
└── kanoaCustomCore/com.inductiveautomation.perspective/views/training/receiveMaterial/view.json   # C3
```

**Structure Decision**: Extend the existing receiving module and the existing page. No new files, views or components.

## Complexity Tracking

| Deviation | Why needed | Simpler alternative rejected because |
|---|---|---|
| New method `confirmOrderReceipt` | Several lots must move and the order must close only if all moved, serialized per order. That business logic must not live inline in the view (VI). | Inline handler script: puts business rules in the view and duplicates the module's lock and transfer code. |
| `sourceBasePath` on `_performTransfer` | Lots may be anywhere, not only at a truck (spec). | Copying the helper: duplicates verified transfer and reconciliation code. |
