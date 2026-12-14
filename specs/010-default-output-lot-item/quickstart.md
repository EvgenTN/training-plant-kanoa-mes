# Quickstart / Validation: 010

## Prerequisites

- Local stack up. Restart the Gateway after the change (ask first).
- Use an open receiving order with a known item, for example `RCV002` or `0001` (Corn Syrup, kg). Any order works; the scenarios save a lot but never close the order.
- Saving a lot consumes one RCV serial number and adds a lot event. Remove test lots with the LOE delete action if needed.

## Static checks

| # | Check | Expected |
|---|---|---|
| S1 | JSON parse of `receiveMaterial`, `lotOperationEditor` and `outputLotEventEditor` `view.json` | OK |
| S2 | Jython 2.7.4 compile of the changed scripts: LOE "+" handler, OLE `lotEventInfo` transform | OK |
| S3 | `git diff --stat` of `kanoaAPP` | empty |
| S4 | The diff of the three views contains only the C1–C4 elements from [contracts/view-interfaces.md](contracts/view-interfaces.md) | yes |

## Perspective scenarios (`kanoaCustom` session, Receive Material)

| # | Steps | Expected |
|---|---|---|
| V1 | Open an order with Corn Syrup / kg. Press **+** in Output Lots. | Item label and tree selector show `Training Plant\RM\Liquid\Corn Syrup`. Unit = kg. Order and lot name defaults are as before. |
| V2 | In V1, enter a quantity and Save. | Lot saved with Corn Syrup and kg (check in Output Lots or `getLotActivity`). |
| V3 | Press **+**, pick a different item (for example Sugar), then Save. | Lot saved with Sugar. The unit stays as shown. |
| V4 | Press **+** and clear the Item selection. | Item empty, unit unchanged, Save hidden (existing rule: item required). |
| V5 | Press **+** and change the unit to `units`, then Save. | Lot saved in `units`. |
| V6 | Pencil (edit) on an existing lot whose item differs from the order's. | Shows the lot's own item and unit. No default applied. |
| V7 | Go back to the schedule, open a second order with a different item (for example `Rcv01`, Sugar), and press **+**. | Item = Sugar. The previous order's item is not reused. |
| V8 | Watch the Gateway log during V1–V7. | No script errors from LOE or OLE. No repeated `outputLotItemSelected` prints (no message loop). |
