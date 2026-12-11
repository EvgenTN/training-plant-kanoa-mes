# Feature Specification: Show Previously Received Lots for the Order

**Feature Branch**: `007-show-order-received-lots`

**Created**: 2026-12-11

**Status**: Draft

**Input**: User description: "On the page training/receiveMaterial in the component components/lotOperationEditor there is a table Output Lots. Requirements: If there is already Lots previously received (linked) for the selected order, they should be shown in this table"

## Context (current behavior)

- Each time the operator opens Receive Material for an order, the lot operation editor starts a **new, empty receive session**. The Output Lots table only lists lots added during that session.
- Lots received for the same order in earlier sessions are not shown, even though each of them is recorded against the order. Example on the local stack: order **Rcv01** already has 7 received lots (RCV00002, RCV00008–RCV00013) spread over 6 earlier receive sessions, but its Output Lots table opens empty.
- Some older received lots carry no order (for example RCV00005 and RCV00007). They are not linked to any order.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - See lots already received for this order (Priority: P1)

An operator opens Receive Material for an order that has been partly received before. The Output Lots table immediately lists every lot already received against that order, with its lot number, item, quantity, unit, state, location, transport and time. The operator can see what has arrived so far before adding another lot, and avoids receiving the same delivery twice.

**Why this priority**: This is the requested behavior. Without it the operator cannot see the order's receiving history on the screen where they record receipts.

**Independent Test**: Open Receive Material for Rcv01 and check that the table lists its 7 previously received lots and nothing else.

**Acceptance Scenarios**:

1. **Given** an order with lots received in earlier sessions, **When** the operator opens Receive Material for it, **Then** the Output Lots table lists all of those lots without any extra action.
2. **Given** an order with no received lots, **When** the operator opens Receive Material, **Then** the Output Lots table is empty, as it is today.
3. **Given** a lot received for a **different** order, or a lot that has no order, **When** the operator opens Receive Material for this order, **Then** that lot is **not** listed.
4. **Given** the table already lists earlier lots, **When** the operator adds a new lot with **+** and it saves successfully, **Then** the table lists the earlier lots **and** the new one.
5. **Given** the operator moves from order A to order B, **When** Receive Material for B opens, **Then** only B's lots are listed, none of A's.

---

### User Story 2 - Continue receiving the order later: add, edit and remove any of its lots (Priority: P1)

Receiving an order can take several visits. The operator adds some lots, closes the screen and does other work. The order stays open because the page itself is never confirmed. Later the operator reopens Receive Material for the same order and carries on: they add more lots, and they **edit or remove any lot of the order, including lots created on earlier visits**. From the operator's point of view the order has one continuous list of received lots. When a lot was added makes no difference.

**Why this priority**: This is the operator's real workflow. Seeing earlier lots without being able to correct them would force a switch to other screens.

**Independent Test**: Open Rcv01, edit an earlier lot's quantity, delete another earlier lot, add a new lot, then close and reopen the screen. The list reflects all three changes, and the untouched lots keep their original details.

**Acceptance Scenarios**:

1. **Given** a lot added on an earlier visit is selected, **When** the operator edits it and saves, **Then** the change is stored, and the lot keeps its original receive time and receive location unless the operator changed those fields.
2. **Given** a lot added on an earlier visit is selected, **When** the operator deletes it and confirms, **Then** it disappears from the list and stays gone after the screen is reopened.
3. **Given** an earlier lot was edited or deleted, **When** the operator looks at the order's other lots, **Then** none of them changed, moved, or were duplicated.
4. **Given** lots from earlier visits are listed, **When** the operator adds a new lot, **Then** the earlier lots are not changed, and the new lot appears alongside them.
5. **Given** a lot added on the current visit, **When** the operator edits or deletes it, **Then** it behaves exactly like an earlier lot. There is no visible difference between them.

### Edge Cases

- **Many earlier lots**: an order with dozens of receipts still lists all of them. The table scrolls, and the newest lot appears first.
- **Lot later moved or consumed**: a lot received for the order is still listed even after it was moved to another location or its state changed. The table shows its current state and location.
- **Earlier receive session with a different "At" location**: earlier lots are listed regardless of where they were received.
- **Disabled or deleted lot records**: lots whose receive record was removed are not listed.
- **No order selected or order not found**: the table shows nothing extra and the screen behaves as today.
- **Other lot operations on the same order** (for example a later transfer or consumption): only the **receipt** of a lot counts. Other operations on the order's lots do not add rows.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: When Receive Material opens for an order, the Output Lots table MUST list every lot previously received against that order, with no operator action.
- **FR-002**: A lot counts as "previously received for the order" when it was recorded as an output of a **Receive** operation and linked to that order. Lots linked to other orders, lots with no order, and lots produced by other operations MUST NOT be listed.
- **FR-003**: Lots added in the current session MUST appear in the same table, together with the earlier lots, as soon as they are saved.
- **FR-004**: Each listed lot MUST show the same columns the table shows today: Lot #, Order #, Item, Qty, UOM, Lot State, Location, Transport and Time.
- **FR-005**: The table MUST list the newest lot first.
- **FR-006**: The operator MUST be able to edit and delete **any** listed lot of the order, whether it was added on the current visit or an earlier one, with the same buttons and editor. Editing or deleting one lot MUST NOT change, move or duplicate any other lot of the order.
- **FR-006a**: An edited earlier lot MUST keep its original receive time and receive location unless the operator explicitly changes them in the editor.
- **FR-006b**: Adding a new lot MUST NOT alter any earlier lot of the order. Earlier lots stay recorded as received when and where they originally were.
- **FR-007**: Showing earlier lots MUST NOT change the existing receive flow: the Receive lock, the + button, the output lot defaults (RCV serial, location, order #), saving, and the input lots section.
- **FR-008**: When the order changes, the list MUST be rebuilt for the new order. No lot from the previous order may remain.
- **FR-009**: Where the lot operation editor is used without an order (anywhere other than Receive Material), its behavior MUST stay exactly as it is today.

### Key Entities

- **Order (production order)**: the order being received. It is identified on the screen by its order number.
- **Received lot**: a lot recorded as the output of a Receive operation and linked to an order. Attributes shown: lot number, item, quantity, unit, state, location, transport and time.
- **Receive record (technical)**: the system records each save of receipts as a separate receive record with its own time and location, and each lot belongs to one of them. The operator never sees these records: the order is shown as one continuous list. They matter only so that earlier lots keep their original receive time and location (FR-006a, FR-006b).

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: For an order with earlier receipts (Rcv01 on the local stack), 100% of its received lots (7 today) are listed when Receive Material opens, and 0 lots from other orders or with no order are listed.
- **SC-002**: The table is filled within 2 seconds of the screen opening.
- **SC-003**: After a new lot is saved, the table shows the previous count plus one, with no reload.
- **SC-004a**: Editing or deleting an earlier lot changes only that lot. A reopen shows the change, and every other lot of the order is identical to before (same count, quantities, locations and times).
- **SC-004**: Adding a lot, the Receive lock and the output lot defaults pass the same checks as before the change.

## Assumptions

- The link between a lot and an order is the order recorded on the lot's receive record. That record is filled when the lot is added through the output lot editor with an Order #.
- "Previously received" means received through a **Receive** operation, whether on this screen or anywhere else in the MES. The lot only has to be linked to the order.
- Lots with no order cannot be matched and stay hidden. Linking them to an order is out of scope.
- The table's columns and look stay as they are. No column distinguishes earlier lots from lots added on the current visit (User Story 2, scenario 5).
- The same permission that allows adding, editing and deleting lots today applies to earlier lots too. No new permission is introduced.
- **Clarification (2026-12-11)**: the user chose option B. Earlier lots can be edited and deleted like new ones. The user explained that the operator may leave and return to the same open order several times, and must be able to continue adding, editing and removing lots.
- The receive quantity summary elsewhere on Receive Material is not part of this feature.
