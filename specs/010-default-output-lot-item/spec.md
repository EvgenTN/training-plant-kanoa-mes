# Feature Specification: Default the Output Lot Item and Unit to the Order's

**Feature Branch**: `010-default-output-lot-item`

**Created**: 2026-12-14

**Status**: Draft

## Clarifications

### Session 2026-12-14

- Q: Should the unit also default from the order? → A: Yes. The unit starts as the order's unit (FR-005).

**Input**: User description: "There is a view training/receiveMaterial. from the view user can start components/outputLotEventEditor by clicking "+" button. I want to fill the Item field (in components/outputLotEventEditor) with value from order oppened on training/receiveMaterial by default."

## Context

On the Receive Material screen, the operator receives material for one receiving order. The order
already names its material (item), for example a raw material delivered by truck. To record a
received lot, the operator presses **+** in the lot section, which opens the Output Lot Event
Editor. Today the editor's **Item** field opens empty, so the operator has to find and pick the
same material that the order already names. That costs time and risks picking the wrong item.

The editor already pre-fills other values when it is opened from Receive Material: the order
number, the lot name from the receiving serial, and the location. This feature adds the item to
those defaults.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - New lot starts with the order's item (Priority: P1)

An operator opens a receiving order on Receive Material and presses **+** to add a received lot.
The Output Lot Event Editor opens with **Item** already set to the order's material. The operator
enters the quantity and saves without touching the Item field.

**Why this priority**: This is the whole request. It removes a manual lookup from every received
lot and prevents lots from being recorded against the wrong material.

**Independent Test**: Open an order whose material is known, press **+**, and check that Item
shows that material. Save the lot and check that it is recorded with the order's material.

**Acceptance Scenarios**:

1. **Given** Receive Material shows an order for material M in unit kg, **When** the operator presses **+**, **Then** the editor opens with Item = M and Unit = kg.
2. **Given** the editor opened with Item = M and Unit = kg, **When** the operator enters a quantity and saves, **Then** the new lot is recorded with item M in kg.
3. **Given** the editor opened with Item = M, **When** the operator picks a different item and saves, **Then** the lot is recorded with the item the operator picked.
4. **Given** the editor opened with Item = M, **When** the operator clears the Item field, **Then** the field stays empty and the editor behaves as it does today for an empty item.

---

### User Story 2 - Existing behavior elsewhere is unchanged (Priority: P2)

Everywhere else the editor behaves as it does today:
- When it opens on an existing lot (edit), it shows that lot's recorded item.
- When it opens from a screen that has no order item to pass, Item starts empty.

**Why this priority**: The editor is shared. A default meant for receiving must not overwrite
recorded data or change other screens.

**Independent Test**: Edit an existing lot from Receive Material and check that the Item shown is
the lot's own item, even if it differs from the order's. Open the editor from another screen and
check that Item starts empty.

**Acceptance Scenarios**:

1. **Given** an existing lot recorded with item N on an order for material M, **When** the operator edits that lot, **Then** Item shows N.
2. **Given** the editor is opened from a screen that passes no item, **When** it opens, **Then** Item is empty, as today.

---

### Edge Cases

- **The order has no material**: Item starts empty, as today, and no error appears.
- **The order's material is disabled or not found**: Item starts empty, and no error appears.
- **The order changes while the screen stays open**: the next **+** uses the material of the order now shown, not the previous one.
- **The order's material is not in the list of items allowed for the Receive operation**: the default is still applied, because the order defines what is received. Saving follows the editor's existing rules for that item.
- **The order has a material but no unit, or a disabled unit**: Item is pre-filled, and the unit keeps today's default (FR-005).

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: When the Output Lot Event Editor is opened with **+** from Receive Material for a new lot, the Item field MUST start set to the material of the order currently shown on Receive Material.
- **FR-002**: The operator MUST be able to change or clear the pre-filled Item before saving. The saved lot MUST use the item shown at the moment of saving.
- **FR-003**: When the editor opens an existing lot, Item MUST show that lot's recorded item. The order default MUST NOT be applied.
- **FR-004**: When the editor is opened from anywhere that does not provide an order item, Item MUST start empty, as today.
- **FR-005**: When the item is pre-filled from the order (FR-001), the unit of measure MUST also start as the order's unit, for example kg. The operator MUST be able to change it before saving. If the order has no unit, or its unit is not an enabled unit, the unit keeps today's default ("units").
- **FR-006**: If the order has no material, or its material cannot be found among enabled items, Item MUST start empty without an error message.
- **FR-007**: The pre-filled Item MUST be shown the same way as an item the operator picked by hand: the same item path text and the same selection in the item selector.
- **FR-008**: The other existing defaults of the editor MUST NOT change: order number, serial lot name, location, quantity, lot state and comment.

### Key Entities

- **Receiving order**: the order shown on Receive Material. Relevant attributes: its material (item) and unit of measure.
- **Item**: a material defined in Kanoa, identified by its item path, for example the raw material being delivered.
- **Output lot event**: the received lot being recorded. Attributes include item, unit, quantity, location and lot name.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: In 100% of new lots added with **+** on an order that has a material, the editor opens with Item set to that material and the unit set to the order's unit.
- **SC-002**: An operator can record a received lot for the order's material without opening the item selector, saving at least one selection step per lot.
- **SC-003**: Editing existing lots shows the recorded item in 100% of cases. No existing lot's item changes because of this feature.
- **SC-004**: Opening the editor from any screen other than Receive Material shows no change in behavior.

## Assumptions

- The order shown on Receive Material already carries its material. This is true today: the order details include the item identifier and name.
- Only new lots added with **+** get the default. The edit (pencil) action opens recorded lots unchanged.
- The default is a suggestion, not a lock. Locking the item to the order is out of scope.
- The Output Lot Event Editor and the Lot Operation Editor are this project's custom components in `kanoaCustomCore`, extended in features 005–008. Extending them for this default needs a renewed Kanoa-first approval under constitution Principle VI, recorded in the plan.
- The input lot editor (input lots, the other **+** in the Lot Operation Editor) is out of scope.
