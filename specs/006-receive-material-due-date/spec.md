# Feature Specification: Receive Material Due Date

**Feature Branch**: `006-receive-material-due-date`

**Created**: 2026-12-11

**Status**: Draft

**Input**: User description: "in training/receiveMaterial there is a label "Scheduled date" which doesn't actually working. In training/receivingOrdersSchedule there is a Due Date for every order. A task is: rename "Scheduled date" to "Due Date" and make corresponding binding so the system shows correct due date for the order on receiveMaterial page"

## Context (current behavior)

- The Receive Material screen has a field captioned **"Schedule Date"**. For every order its value reads **"Unavailable"**, even when the order has a due date.
- The Receiving Orders Schedule shows a **Due Date** for each order in the table. This is the order's own due date, shown as `MM/DD/YYYY`.
- The operator opens Receive Material by selecting an order on the schedule. The order details handed to Receive Material leave out the due date. As a result, the field has nothing to show.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - See the order's due date while receiving (Priority: P1)

An operator selects an order on the Receiving Orders Schedule and opens Receive Material. The order header shows a field captioned **"Due Date"**. It holds the same due date the schedule showed for that order. The operator can confirm they are receiving against the right order and see how urgent it is, without going back to the schedule.

**Why this priority**: This is the whole feature. The field is wrong today in both caption and value, so operators cannot trust it.

**Independent Test**: Open Receive Material for an order that has a due date. Compare the "Due Date" value with the Due Date column for that order on the schedule.

**Acceptance Scenarios**:

1. **Given** an order whose due date is shown on the schedule, **When** the operator opens Receive Material for that order, **Then** the header shows a field captioned "Due Date" with that same calendar date.
2. **Given** Receive Material is open, **When** the operator looks at the order header, **Then** no field is captioned "Schedule Date" or "Scheduled date".
3. **Given** two orders with different due dates, **When** the operator opens Receive Material for each in turn, **Then** each screen shows its own order's due date, never the previous order's.
4. **Given** an order that has no due date, **When** the operator opens Receive Material, **Then** the Due Date field shows a clear placeholder ("Unavailable") instead of a wrong or blank value. The rest of the screen works as before.

### Edge Cases

- **Order has no due date**: the field shows "Unavailable", and receiving is not blocked.
- **The schedule used the due date as the planned start**: when no schedule blocks exist, the schedule falls back to listing orders by due date. In that case the "scheduled start" and the due date are the same value. Due Date must still come from the order's due date, not from the schedule entry.
- **Due date changed after the schedule was loaded**: Receive Material shows the due date currently stored on the order. The order is already reloaded fresh when the screen opens.
- **Order opened without going through the schedule** (only an order identifier given): the due date is still shown, because it comes from the order itself.
- **Time-of-day part**: the due date is shown as a date only, so the time zone offset of a midnight value must not move it to the previous or next day compared with the schedule.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The Receive Material order header MUST caption the field "Due Date" in place of "Schedule Date".
- **FR-002**: The Due Date field MUST show the due date stored on the selected production order. This is the same value as the Due Date column of the Receiving Orders Schedule for that order.
- **FR-003**: The Due Date MUST use the same date-only format as the schedule (`MM/DD/YYYY`). The calendar date MUST be the same as the one the schedule shows for the order.
- **FR-004**: When the order has no due date, the field MUST show "Unavailable".
- **FR-005**: The due date MUST come from the order record each time the screen opens. A value cached from an earlier screen or a different order MUST NOT be shown.
- **FR-006**: The change MUST NOT alter any other Receive Material field or behavior, including order number, description, material, target and received quantities, status, notes, the lot operation editor, and the receive action. It MUST NOT alter anything on the Receiving Orders Schedule.
- **FR-007**: The due date MUST be read-only on Receive Material. Operators cannot edit it there.

### Key Entities

- **Production Order**: the Kanoa order being received. Its relevant attributes are the order number and the **due date**, which may be empty. The due date is the source of truth for both screens.
- **Receiving order summary**: the subset of order details Receive Material uses to fill its header. It must now also carry the due date.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: For every order with a due date that is opened from the schedule, Receive Material shows the same calendar date as the schedule (100% match across at least 3 orders with different due dates).
- **SC-002**: The caption "Schedule Date" or "Scheduled date" no longer appears on Receive Material.
- **SC-003**: Orders without a due date show "Unavailable", and receiving still completes for them.
- **SC-004**: Other Receive Material header values and the receive flow look and behave the same before and after the change.

## Assumptions

- The "Scheduled date" label the user named is the field currently captioned "Schedule Date". The order header has no other date field.
- "Correct due date" means the order's due date, which is the value the schedule's Due Date column shows. It does not mean the schedule entry's planned start time.
- The date is shown in the schedule's date-only format (`MM/DD/YYYY`). The current screen formats it with a time (`MM/dd/yyyy HH:mm`); that format is dropped so both screens look alike.
- The value shown when no date exists stays "Unavailable", the screen's existing wording.
- The due date can be read from the order record the system already loads when Receive Material opens. No new data needs to be stored.
- Only the Receive Material screen and the order details it receives are in scope. Editing due dates and changing the schedule are out of scope.
