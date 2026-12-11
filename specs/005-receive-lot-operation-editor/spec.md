# Feature Specification: Receive Lot Operation Editor

**Feature Branch**: `005-receive-lot-operation-editor`

**Created**: 2026-12-11

**Status**: Draft

**Input**: User description: "In KanoaCustomCore project, in Perspective, there is View in folder "training" - receiveMaterial. Among others it use embeded view with the component "components/lotOperationEditor". That component currently just was copied from KanoaApp project. The task is to adjust it for such requirements: 1. The operation dropdown should be pre-selected with "Receive" option and be readOnly (or could be replaced with just label). Output lots table should be shown by default as well. Once clicking on + icon in Output lots it should be possible to add lot successfully. For this the system use another component "components/outputLotEventEditor", which also was copied from KanoaApp project. Also, once the component outputLotEventEditor is shown it should show the next information by default: Serialization - RCV (if exist in db, othervise - empty); location; Order # (we have this number in ReceiveMaterial screen as a label); other fields should be pre-defined same way as it is done today"

## Context

The Receive Material screen embeds a lot operation editor so that the operator can record the lots that a receipt creates. The project copied the editor and its output lot editor from the vendor application without changes. The copies show every lot operation, start with no operation selected, and open the vendor's output lot editor instead of the project's copy. Adding an output lot works today, but the operator must choose the operation by hand and fill every lot field from scratch.

The add flow depends on the selected operation. Fixing the operation to Receive, or showing it as a label, must not break adding a lot.

This feature turns the embedded editor into a receiving-only editor. The operation is fixed to Receive, the Output Lots section is visible straight away, and the output lot editor opens with the receiving values the screen already knows.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Lot operation is fixed to Receive (Priority: P1)

As a receiving operator, I want the lot operation on the Receive Material screen to already be set to Receive and not changeable, so that every lot I record here is a receipt and I cannot record a different operation by mistake.

**Why this priority**: The screen exists only for receiving. A wrong operation records the wrong inventory movement, and choosing the operation by hand on every receipt adds a step with no value.

**Independent Test**: Open Receive Material for an eligible order and look at the lot operation area. Verify that it shows Receive and cannot be changed.

**Acceptance Scenarios**:

1. **Given** an eligible order is selected and the Receive operation exists, **When** the Receive Material screen opens, **Then** the lot operation shows "Receive" without any operator action.
2. **Given** the lot operation shows Receive, **When** the operator tries to change or clear it, **Then** the operation cannot be changed or cleared, because it is shown either as a read-only selector or as a plain label.
3. **Given** the Receive operation is not defined in the system, **When** the screen opens, **Then** the operator sees a clear message that the Receive operation is not configured, and cannot add output lots.
4. **Given** the operation is fixed to Receive, **When** the operator selects + in Output Lots and saves a valid lot, **Then** the lot is recorded exactly as it is today when Receive is chosen by hand.

---

### User Story 2 - Add an output lot from the Receive Material screen (Priority: P1)

As a receiving operator, I want to see the Output Lots table as soon as the screen opens and add a lot with the + action, so that I can record the received lot in the same workflow as the receipt.

**Why this priority**: Recording the received lot is the outcome the embedded editor exists for. It works today and must keep working once the operation is fixed to Receive.

**Independent Test**: Open Receive Material, check that the Output Lots table is visible without any other action, select +, fill the remaining required fields, and save. Verify that the new lot appears in the Output Lots table and exists in the MES under the Receive operation.

**Acceptance Scenarios**:

1. **Given** the Receive Material screen opens with the Receive operation set, **When** the operator views the lot operation editor, **Then** the Output Lots section and its table are visible without selecting anything first.
2. **Given** the Output Lots section is visible and the operator may create lots, **When** the operator selects +, **Then** the project's output lot editor opens.
3. **Given** the output lot editor is open with valid values, **When** the operator saves, **Then** the lot is recorded under the Receive operation, the editor closes, and the new lot appears in the Output Lots table without reloading the screen.
4. **Given** the save fails, **When** the outcome is known, **Then** the operator sees an actionable error message, the editor stays open with the entered values, and no partial lot is recorded.
5. **Given** a save is in progress, **When** the operator selects Save again, **Then** no duplicate lot is recorded.

---

### User Story 3 - Output lot editor opens with receiving defaults (Priority: P2)

As a receiving operator, I want the output lot editor to open with the RCV serialization, the receiving location, and the order number already filled in, so that I only enter what is unique to this lot.

**Why this priority**: Prefilled values reduce typing and errors, but a lot can still be recorded without them, so this comes after the core add flow.

**Independent Test**: With the RCV serialization defined, open the output lot editor from Receive Material for an order with a known number and location. Verify that serialization is RCV with a generated lot name, that the location is set, and that the order number matches the screen's Order Number label. Remove or disable RCV and repeat: serialization is empty.

**Acceptance Scenarios**:

1. **Given** an enabled serialization named RCV exists, **When** the output lot editor opens for a new lot, **Then** RCV is selected and the lot name is generated from it in the same way as a manual selection of RCV.
2. **Given** no enabled RCV serialization exists, **When** the output lot editor opens, **Then** serialization is empty, no error is shown, and the operator can still enter or generate a lot name.
3. **Given** an asset is chosen in the lot operation editor's "At" selector, **When** the output lot editor opens, **Then** the location field shows that asset.
4. **Given** the Receive Material screen shows an order number, **When** the output lot editor opens, **Then** the order number field shows the same number and the lot is linked to that order when saved.
5. **Given** the output lot editor opens, **When** the operator looks at all other fields (item, quantity, unit, lot state, reason, date, transport, comment), **Then** they are filled in the same way as in the current editor.
6. **Given** a prefilled value, **When** the operator changes it before saving, **Then** the saved lot uses the operator's value.

---

### Edge Cases

- The Receive operation exists more than once or under a different letter case: the system selects the one named "Receive", matching names without regard to case.
- More than one enabled serialization is named RCV: the system uses the first one, and the operator can still choose another.
- The order number is missing or shown as the unavailable placeholder: the order number field stays empty instead of showing the placeholder.
- No asset is chosen in the "At" selector: the Output Lots table is visible, but + is unavailable and its hint says to choose a location in "At" first. Once an asset is chosen, + opens the editor with that location.
- The operator opens the output lot editor and closes it without saving: no lot is recorded, and the RCV serialization counter does not advance.
- The operator lacks permission to create lots: the + action is unavailable, as in the current editor.
- The operator leaves Receive Material after adding a lot but before confirming the receipt: the lot stays recorded. This feature does not undo it.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The embedded lot operation editor on Receive Material MUST select the lot operation named "Receive" automatically when it loads, without operator action.
- **FR-002**: The lot operation MUST NOT be changeable or clearable by the operator on this screen. It MUST be shown as a read-only selector or as a plain label that reads "Receive".
- **FR-003**: If no lot operation named "Receive" exists, the editor MUST show a clear "Receive operation is not configured" message and MUST NOT allow output lots to be added.
- **FR-004**: The Output Lots section, including its table and actions, MUST be visible as soon as the editor loads with the Receive operation, without depending on any other operator selection.
- **FR-005**: Selecting + in the Output Lots section MUST open the project's own output lot editor, not the vendor copy.
- **FR-006**: The output lot editor MUST receive the context it needs to save a lot under the Receive operation: operation, operation event, location, and order number.
- **FR-007**: Saving a valid lot from the output lot editor MUST record the lot under the Receive operation, close the editor, and refresh the Output Lots table so the new lot appears.
- **FR-008**: A failed save MUST show an actionable error, keep the editor open with the entered values, and record nothing. Repeating a save MUST NOT create a duplicate lot.
- **FR-009**: When the output lot editor opens for a new lot, it MUST select the enabled serialization named "RCV" if one exists and generate the lot name from it, as a manual selection would. If none exists, serialization MUST be empty and no error is shown.
- **FR-010**: When the output lot editor opens for a new lot, the location MUST default to the asset chosen in the lot operation editor's own "At" selector. Adding an output lot MUST be unavailable until an asset is chosen there.
- **FR-011**: When the output lot editor opens for a new lot, the order number field MUST default to the order number shown in the Receive Material screen's Order Number label. If the order number is unavailable, the field MUST be empty.
- **FR-012**: All other output lot fields MUST keep the defaults and behaviour of the current editor.
- **FR-013**: Every prefilled value MUST remain editable by the operator unless it is already read-only in the current editor.
- **FR-014**: A lot MUST be recorded as soon as the operator saves it in the output lot editor, independent of the Receive Material screen's Confirm. Leaving the screen with Back does not remove lots that were already saved.
- **FR-015**: Existing permission rules for creating, editing, and deleting lots MUST continue to apply.
- **FR-016**: The changes MUST apply only to the project's copies used by Receive Material. Vendor views and other screens that use the vendor editors MUST behave as before.
- **FR-017**: Adding an output lot MUST keep working after the operation is fixed to Receive. A read-only selector or a label MUST still supply the selected operation and its operation event to the add flow, exactly as an operator selection does today.

### Key Entities

- **Lot Operation (Receive)**: The named MES operation under which received lots are recorded. It is identified by its name, "Receive".
- **Lot Operation Event**: One occurrence of the Receive operation at a location and time. It groups the output lots of one receipt.
- **Output Lot**: A lot created by the Receive operation. It has a lot name, item, quantity and unit, lot state, location, date, optional comment, and an optional link to an order.
- **Serialization (RCV)**: A named lot-numbering scheme with a prefix, counter, padding, and suffix. It generates the next lot name for received lots.
- **Receiving Order**: The order being received on the screen. Its order number links the output lot to the order.
- **Location**: The asset where the received lot is placed. It defaults to the asset chosen in the lot operation editor's "At" selector.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: In 100% of screen openings where the Receive operation exists, the operation shows Receive and the Output Lots table is visible, without operator selection.
- **SC-002**: An operator can add a received lot, from selecting + to seeing it in the Output Lots table, in under 1 minute with the defaults applied.
- **SC-003**: In 10 consecutive test additions with valid input, 10 lots are recorded under the Receive operation, and none is a duplicate.
- **SC-004**: When RCV exists and the order has a number, the operator only has to enter lot-specific values such as quantity. Serialization, lot name, location, and order number need no typing.
- **SC-005**: Screens outside Receive Material that use the vendor lot editors show no change in behaviour.

## Assumptions

- The Receive operation and, optionally, the RCV serialization are configured as MES master data. This feature does not create them.
- "RCV" and "Receive" are matched by name, without regard to letter case.
- The order number shown on Receive Material is the business number of the order the lot should be linked to.
- "Order #" in the output lot editor is its existing order field. Prefilling it links the lot to the order in the same way as manual entry.
- The Input Lots section keeps its current behaviour: it is shown only when the Receive operation is configured to consume input lots.
- Edit and delete of output lots keep their current behaviour. Only the add flow and defaults change.
- Both editors were copied into the project from the vendor application. Changing them is in scope. Under the constitution's Kanoa-first principle, approval to keep and customize these project-local copies, rather than use the vendor views unchanged, MUST be recorded in the plan or pull request before implementation.
- The Receiving Truck input is out of scope here. It will be removed from Receive Material in a separate task, so it is not used as a lot location.
- Verification is done against the local Gateway with a test order, as the constitution requires.
