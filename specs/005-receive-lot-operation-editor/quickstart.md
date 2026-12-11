# Quickstart: Validate the Receive Lot Operation Editor

**Feature**: [spec.md](./spec.md) | **Contract**: [contracts/view-interfaces.md](./contracts/view-interfaces.md)

## Prerequisites

1. The local stack is running: `docker compose up -d`. The Gateway is reachable on port 8088.
2. KanoaMES master data:
   - A lot operation **Receive** exists, is enabled, has **Allow Output Lots** on, and has at least one asset link, such as a receiving tank area.
   - Serial number **RCV** exists and is enabled. It is removed or disabled only for scenario V5.
   - A production order eligible for receiving appears on `training/receivingOrdersSchedule`.
3. The test user has the Kanoa `configureLots` permission (or is a Gateway admin).

## Static checks

```bash
cd /home/yevhen/Projects/training-plant-kanoa-mes
V=services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views
for f in components/lotOperationEditor components/outputLotEventEditor training/receiveMaterial; do
  python3 -m json.tool "$V/$f/view.json" > /dev/null && echo "OK $f"
done
# vendor views untouched (FR-016)
git diff --stat -- services/ignition/projects/kanoaAPP
```

Expected: three `OK` lines and an empty diff for `kanoaAPP`.

After editing the JSON on disk, use Designer to trigger a project scan, or restart the Gateway, so the session loads the new views.

## Scenarios

| # | Steps | Expected |
|---|-------|----------|
| V1 | Open the schedule, select the order, and open Receive Material. | The lot operation shows **Receive**, is disabled, and has no clear (×) icon. The **Output Lots** table is visible. **+** is disabled, and its tooltip says to select a location in "At" first. (FR-001, FR-002, FR-004) |
| V2 | Pick an asset in **At**. Select **+**. | The **project** output lot editor opens. The popup is titled "Output Lot Event Editor". Check that it is the project copy by running `git diff` on its view, or temporarily via its debug label. Serialization shows **RCV**, and the lot name preview is prefix + next number + suffix. Location shows the "At" asset. **Order #** equals the Order Number label. Qty is 1, unit is "units", state is "Ok", and the date is now. (FR-005, FR-009, FR-010, FR-011, FR-012) |
| V3 | Choose an item and save. | A success toast appears, the popup closes, and one row is added to Output Lots. In the Kanoa lot screens, the lot exists under the **Receive** operation, is linked to the work order, and sits at the "At" asset. (FR-007, FR-014, FR-017) |
| V4 | Select **+** again, change Order # and location to other values, then save. | A second row is added under the **same** operation event, and it uses the operator's values. (FR-013) |
| V5 | Disable serial RCV, reload the screen, and select **+**. | Serialization is empty and no error is shown. The lot name field is editable, and Auto-gen works. (FR-009) |
| V6 | Cause a save failure, for example with an empty item, which the Kanoa API rejects. Select Save twice quickly. | Save is disabled after the first click. A warning toast appears, the popup stays open with its values, and Save is enabled again. No lot row and no duplicate are added. (FR-008) |
| V7 | After V3, wait for the order data to finish loading, or reload the order section. Select **+** and save. | The lot joins the existing operation event, not a new event. The operation still shows Receive and the "At" asset is kept. (R9 risk, FR-017) |
| V8 | Open + and close the popup without saving. | No lot is added. The next + shows the same RCV preview number, so the counter did not advance. |
| V9 | Disable or rename the Receive operation and reload. | The dropdown reads "Receive operation is not configured", and Output Lots is hidden. (FR-003) Restore the operation afterwards. |
| V10 | Open the vendor lot operation editor in `kanoaMES` (any screen that uses `kanoa/mes/lots/lotOperationEditor`). | The operation can be selected and cleared as before. + opens the vendor output editor. (FR-016) |
| V11 | Log in as a user without `configureLots`. | + is hidden or disabled as today. (FR-015) |

## Evidence for the pull request

Record the static-check output and a pass or fail for V1–V11, with the order number and lot names used, in the pull request Testing section (Constitution Principle V). Save screenshots under `specs/005-receive-lot-operation-editor/evidence/`.
