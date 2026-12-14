# Quickstart: Prefill Output Lot Item From Order

**Feature**: [spec.md](./spec.md) | **Plan**: [plan.md](./plan.md) | **Contracts**: [view-interfaces.md](./contracts/view-interfaces.md)

This is a validation guide, not implementation code. It proves the Item default works end to end on the local Gateway and that the other receiving behaviour is unchanged.

## Prerequisites

- Docker Compose available, with the `proxy` network if using the Traefik hostname (`docker network create proxy`).
- Repository checked out with the feature changes applied.
- A test order with a known item. Use **Rcv01** (already used by spec 007) or another eligible Scheduled / In Progress order with a resolvable item.
- The Receive operation and RCV serialization master data are configured, as in the existing receiving flow.

## Setup

From the repository root:

```bash
cp .env.example .env
# set SA_PASSWORD in .env
docker compose up -d
```

Open the Gateway at `http://localhost:8088` (direct) or `http://kanoa-dev.localtest.me` (Traefik), then open the KanoaMES Perspective app and navigate to the Receiving schedule. Open **Receive Material** for the test order.

## Static checks (before Gateway verification)

Validate each changed view JSON:

```bash
python3 -m json.tool services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/training/receiveMaterial/view.json > /dev/null
python3 -m json.tool services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/components/lotOperationEditor/view.json > /dev/null
python3 -m json.tool services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views/components/outputLotEventEditor/view.json > /dev/null
```

Confirm the export metadata changed with the views:

```bash
git diff -- services/ignition/projects/kanoaCustomCore/com.inductiveautomation.perspective/views
```

Expected: only the three `view.json` files and their sibling `resource.json` files for this feature are changed; no `kanoaAPP` file appears.

## Manual validation scenarios

### V1 — Item is prefilled from the opened order

1. Open Receive Material for Rcv01.
2. Choose the **At** asset if required, then select **+** in Output Lots.
3. Inspect the Item row.

**Expected**: the Item label shows the item of Rcv01 without any item selection, and the item tree shows the same path as selected. This covers FR-001–FR-003 and SC-001.

### V2 — Save records the prefilled item

1. From V1, fill the remaining required lot values (quantity, unit as currently defaulted, state) without touching Item.
2. Select Save.

**Expected**: the popup closes, the new lot appears in Output Lots with the order's item, and the stored lot event has that `itemId`. No duplicate is created by a second Save attempt. This covers FR-002, FR-009, FR-010, FR-011 and SC-002.

### V3 — Operator override wins

1. Open **+** again for the same order.
2. Change the Item selection to a different enabled item, then save.

**Expected**: the saved lot uses the operator's item, not the order default. This covers FR-004.

### V4 — Default follows the current order

1. Leave Receive Material, open it for a different order with a different item, and select **+**.

**Expected**: the Item field shows the new order's item, not Rcv01's. This covers FR-006.

### V5 — Missing or unresolvable item

1. Open an order whose item is missing, disabled, or excluded from the allowed item links, and select **+**.

**Expected**: no misleading item is shown, no blocking error appears, and the operator can choose an item manually. This covers FR-005.

### V6 — Item links are respected

1. With an order whose item exists but is not in the editor's allowed `lotItemLinks`, open **+**.

**Expected**: the Item field is empty; the item cannot be selected from the tree either. This covers FR-005 and the selectability rule in [data-model.md](./data-model.md).

### V7 — Editing keeps the stored item

1. In Output Lots, use the pencil action on an existing lot whose item differs from the order item.
2. Inspect the Item field and save without changing it.

**Expected**: the editor shows that lot's stored item, and the save does not change it to the order item. This covers FR-007 and SC-005.

### V8 — Popup from another screen is unchanged

1. Open the same output lot editor from another screen that does not pass `itemId`.

**Expected**: the Item field behaves exactly as before the change. This covers FR-012.

### V9 — Other defaults are unchanged

1. With RCV and an **At** asset present, open **+** and inspect serialization, lot name preview, location, order number and unit.

**Expected**: all match the pre-change receiving defaults; only Item is newly prefilled. This covers FR-008 and SC-004.

### V10 — Export metadata and repeatability

1. Inspect the diff for the three `resource.json` files.
2. Close and reopen the popup once more, then save a valid lot again.

**Expected**: metadata timestamps/signatures were updated with the view edits; reopening reapplies the default and saving once creates exactly one lot. This covers SC-006 and the export contract in [contracts/view-interfaces.md](./contracts/view-interfaces.md).

## Failure handling

- If a view fails `json.tool`, fix the JSON before Gateway testing.
- If the item is not shown, check that the order has `itemId`, that an enabled item row exists for it, and that `custom.lotItemLinks` does not exclude it.
- If an edited lot shows the order item, verify the default is inside the `lotEventId is None` guard and that the edit button still omits `itemId`.
- Record the commands, observed results and any manual Gateway checks in the pull request Testing section, as required by the project constitution.
