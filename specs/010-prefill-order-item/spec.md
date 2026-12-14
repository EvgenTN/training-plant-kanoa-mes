# Feature Specification: Prefill Output Lot Item From Order

**Feature Branch**: `010-prefill-order-item`

**Created**: 2026-12-14

**Status**: Draft

**Input**: User description: "There is a view training/receiveMaterial. from the view user can start components/outputLotEventEditor by clicking "+" button. I want to fill the Item field (in components/outputLotEventEditor) with value from order oppened on training/receiveMaterial by default."

## Context

The Receive Material screen opens for a specific receiving order. Its embedded lot operation editor shows the Output Lots table; the operator records received goods by selecting **+** there, which opens the project's output lot event editor as a popup.

That popup already opens with receiving defaults for serialization, location and order number. The Item field, however, still starts without the item of the order being received. The operator has to find and select the item by hand on every new lot, even though the screen already knows which order — and therefore which item — is being received.

This feature makes the opened order's item the default selection for the Item field when the popup is started with **+** from Receive Material. It removes a repetitive selection and reduces the risk of recording a received lot against the wrong item. The same popup is also used to edit an existing lot; editing must continue to show that lot's own item.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Output lot editor opens with the order's item (Priority: P1)

As a receiving operator, I want the Item field of the output lot editor to already show the item of the order I opened in Receive Material, so that I can record the received lot without looking up and selecting the item again.

**Why this priority**: This is the requested behaviour and the direct source of wasted clicks and mis-assigned lots. Without it the operator repeats the same item selection for every lot of every order.

**Independent Test**: Open Receive Material for an order with a known item, select **+** in Output Lots, and confirm that the Item field shows that order's item without any operator action.

**Acceptance Scenarios**:

1. **Given** Receive Material is open for an order with an item, **When** the operator selects **+** in Output Lots, **Then** the output lot editor opens with that order's item already selected and visible in the Item field, without any operator action.
2. **Given** the Item field is prefilled from the order, **When** the operator saves the lot without changing it, **Then** the lot is recorded against that same item and appears in the Output Lots table with the correct Item value.
3. **Given** the operator switches to a different order in Receive Material, **When** they select **+** and open the output lot editor, **Then** the Item field shows the item of the newly opened order, not the previous one.
4. **Given** the Item field is prefilled, **When** the operator changes the item before saving, **Then** the lot is recorded against the operator's selection, as it is today.
5. **Given** Receive Material is open for an order whose item cannot be determined, **When** the operator selects **+**, **Then** the editor opens without a misleading item value and without an error that blocks the operator.

---

### User Story 2 - Existing receiving defaults and add flow stay intact (Priority: P2)

As a receiving operator, I want the new item default to leave the rest of the output lot editor unchanged, so that the receiving workflow I already use keeps working.

**Why this priority**: The editor already carries receiving context such as serialization, location and order number. A change to the Item default must not disturb those values or the save, edit and delete behaviour.

**Independent Test**: Open the editor from Receive Material and check that RCV serialization, location, order number and unit are still defaulted as before; save a valid lot and confirm it appears in the Output Lots table exactly as before. Separately, edit an existing lot and confirm its own item is shown.

**Acceptance Scenarios**:

1. **Given** an order with a known item, **When** the output lot editor opens with **+**, **Then** its other default fields keep the values they have today, including RCV serialization when available, location, order number and unit.
2. **Given** a valid lot is saved from the prefilled editor, **When** the save completes, **Then** the editor closes, the lot appears in the Output Lots table, and no duplicate lot is created.
3. **Given** the operator closes the editor without saving, **When** the editor closes, **Then** no lot is recorded and the order is unchanged.
4. **Given** an existing output lot is opened for editing from Receive Material, **When** the editor opens, **Then** it shows that lot's stored item, not the order's item default.
5. **Given** the output lot editor is used from a screen other than Receive Material, **When** it opens, **Then** its Item field behaves exactly as it does today.

---

### Edge Cases

- The order has no item recorded: the Item field starts empty or with its existing default, and the operator can select an item manually.
- The order's item is not found, inactive, or not available for selection in the editor: no broken or unselectable value is shown; the Item field stays empty and the operator can still choose an item manually.
- The order records the item by identity and name but not by its full display path: the Item field still shows a readable description that identifies the order's item, and saving the unchanged default records that same item.
- The operator opens the editor, closes it and opens it again: the Item field is prefilled again from the same order.
- The operator edits or deletes lots received earlier for the order: those lots keep their original item and other details.
- The **+** action is unavailable (for example, no location chosen or no create permission): the Item default is never applied because the editor does not open.
- An order with several lines or candidate items: the item used is the one the Receive Material screen already associates with the opened order; no new item selection UI is added.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: When the output lot editor is opened with **+** from Receive Material for an order with an item, that order's item MUST be already selected in the Item field without operator action.
- **FR-002**: The default MUST use the same item identity the MES uses when an operator selects an item manually, so that saving the unchanged lot records it against the order's item.
- **FR-003**: The Item field MUST visibly identify the order's item, even when the order itself records only the item's identity and name.
- **FR-004**: The prefilled Item selection MUST remain changeable; an operator's change MUST take precedence over the default when the lot is saved.
- **FR-005**: If the opened order has no item, or its item cannot be resolved to a selectable item, the Item field MUST NOT show a misleading value or block opening the editor, and manual selection MUST remain possible.
- **FR-006**: When the operator opens the editor after switching orders, the Item default MUST reflect the order currently open on Receive Material.
- **FR-007**: The order's item MUST default only for a new lot started with **+**. Opening an existing lot for editing MUST continue to show that lot's stored item.
- **FR-008**: Prefilling the Item field MUST NOT change the editor's other defaults or behaviour, including serialization, location, order number, unit, validation, permission checks, save, edit and delete.
- **FR-009**: No lot or order data MUST be written merely by opening the editor with the prefilled Item value; the lot is recorded only on save.
- **FR-010**: Saving a lot with the unchanged default MUST record the lot against the order's item and show that item in the Output Lots table.
- **FR-011**: Repeating a save MUST NOT create a duplicate lot.
- **FR-012**: The new Item default MUST apply only to the output lot editor reached from Receive Material. Any other screen using an output lot editor MUST behave as it does today.

### Key Entities

- **Receiving Order**: The order currently opened on Receive Material. It has an order number, an associated item identity and item description, and a unit.
- **Item**: The MES item selected in the output lot editor's Item field and stored on the output lot. It has an identity used when saving and a readable description used for display.
- **Output Lot**: A lot recorded as an output of the Receive operation. It has a lot number, item, quantity, unit, location, order link and other existing attributes.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: In 100% of tested openings from Receive Material for an order with an item, the output lot editor shows that order's item in the Item field with no operator action.
- **SC-002**: Saving a lot without touching Item records the correct item in 10 out of 10 test cases, with no mismatched or missing item values.
- **SC-003**: The operator no longer needs to open or search the item selector for the default case; adding a valid lot from **+** to seeing it in Output Lots takes under 1 minute.
- **SC-004**: In 100% of tested openings, the other receiving defaults (serialization, location, order number, unit) and the save, edit and delete behaviour are identical to before the change.
- **SC-005**: In 100% of edit openings from Receive Material, the editor shows the existing lot's own item rather than the order default.
- **SC-006**: No lot is created when the editor is opened and closed without saving, and no duplicate lot is created by repeated saves.

## Assumptions

- An order opened on Receive Material has at most one relevant item, and that is the item to use for lots received against the order.
- The order made available to Receive Material already carries the item identity, item description and unit for that order.
- The existing Item field of the project's output lot event editor is used; no new field or selector is introduced.
- The operator-visible item description is resolved from the MES item master when the order itself does not provide the full display path.
- The current defaults for serialization, location, order number and unit remain as implemented for Receive Material. Changing the unit default is out of scope.
- The operator may change the prefilled item, and manual item selection stays available for all other cases.
- The **+** action starts a new lot; the edit action on an existing lot keeps that lot's own values.
- Receive Material, its embedded lot operation editor and the output lot event editor are the project-local copies used by this flow; vendor views and other screens are unchanged. Under the constitution's Kanoa-first principle, approval to keep and customize these copies rather than use vendor views unchanged MUST be recorded in the plan or pull request before implementation.
- Verification is performed against the local Gateway with a test order, as required by the project constitution.
