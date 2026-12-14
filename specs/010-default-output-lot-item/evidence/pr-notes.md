# PR notes: 010 Default the output lot item and unit to the order's

## Summary

On Receive Material, **+** in Output Lots now opens the Output Lot Event Editor with **Item** set to the order's item and **Unit** set to the order's unit, for example Corn Syrup / kg. The operator can change or clear both before saving.

- **`training/receiveMaterial`**: binds the order's `itemId` and `itemUnitId` to the embedded Lot Operation Editor.
- **`components/lotOperationEditor`**: two new optional params, `itemId` and `itemUnitId`. The Output Lots "+" passes them to the editor popup. The pencil (edit) action is unchanged.
- **`components/outputLotEventEditor`**:
  - For a new lot only, item and unit are applied in the existing new-event defaults block. The item must be enabled; the unit is applied only with the item, and only if it is enabled. If a lookup fails, the vendor defaults stay and a warning is logged under `custom.ops.receiving`. No toast is shown.
  - The item tree selector shows the item as selected, using the vendor selector's own `path` preset. The preset comes from a new read-only property `custom.defaultItemPath`, which depends only on the popup params, so it cannot loop with the editor.
- Unchanged: `kanoaAPP`, saving (`sendOutputLotEvent`), the item-selected handler, edit mode, and the other defaults (order, serial, location, quantity, state, comment).
- **Constitution VI**: renewed approval for extending the two component copies was granted on 2026-12-14 for scope C1–C4 (plan.md).

## Testing

- Static checks (`evidence/static-checks.md`): JSON parse; Jython 2.7.4 compile of the 3 changed scripts; `kanoaAPP` diff is empty; the diff holds only C1–C4.
- Gateway and Perspective: see `evidence/gateway-checks.md` and `evidence/quickstart-results.md`.
