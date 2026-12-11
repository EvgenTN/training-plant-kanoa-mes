# Feature Specification: Confirm Receipt, Transfer Lots and Close the Order

**Feature Branch**: `008-confirm-receipt-close-order`

**Created**: 2026-12-11

**Status**: Draft

**Input**: User description: "in KanoaCustomCore project there is training/receiveMaterial view. A requirement is: once there is at least one lot present in Output Lots table (a part of embeded view components/lotOperationEditor, refers to spec 007) , and Destination Tank is selected, then "Confirm" button in the bottom (a part of flxCntActions) is shown. Once it is clicked, the system do the transfer for the lots related to this order from lots location to Destination Tank. Change Order status to "Closed". The page is closed, redirecting to Home"

## Context

The Receive Material page is where an operator records the material delivered for one order. Since feature 007, the Output Lots table lists every lot received for the selected order, including lots from earlier visits, and the operator can add, edit or delete them over several visits while the order stays open.

The page also has a Destination Tank selector and a **Confirm** button at the bottom. This feature gives Confirm its final meaning: it completes the receipt. All the order's lots go into the chosen tank, and the order is closed. The page's earlier Confirm behaviour (receiving a single quantity typed into Actual Qty) is replaced.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Confirm becomes available only when the receipt can be completed (Priority: P1)

The operator opens Receive Material for an order. The Confirm button is not shown until the order has at least one lot in Output Lots **and** a Destination Tank is selected. As soon as both are true, Confirm appears; if either stops being true (the last lot is deleted, or the tank selection is cleared), Confirm disappears again.

**Why this priority**: It prevents the operator from closing an order that has nothing received or nowhere to put it. It is also the visible entry point to the whole feature.

**Independent Test**: Open an order with no lots and no tank: no Confirm. Select a tank only: no Confirm. Add a lot: Confirm appears. Delete the lot: Confirm disappears.

**Acceptance Scenarios**:

1. **Given** an order with no lots in Output Lots, **When** the operator selects a Destination Tank, **Then** Confirm is not shown.
2. **Given** an order with at least one lot and no Destination Tank selected, **When** the page is shown, **Then** Confirm is not shown.
3. **Given** an order with at least one lot (from this or an earlier visit), **When** the operator selects a Destination Tank, **Then** Confirm is shown.
4. **Given** Confirm is shown, **When** the operator deletes the last lot or clears the tank selection, **Then** Confirm is hidden again.

---

### User Story 2 - Confirm moves the order's lots to the tank, closes the order and returns Home (Priority: P1)

With Confirm shown, the operator clicks it. There is no extra confirmation dialog: the click starts the process straight away. The system moves every lot of this order from wherever it currently is (for example the truck or receiving location where it was recorded) into the selected Destination Tank, with its full current quantity. When all lots are in the tank, the order's status becomes **Closed**, the Receive Material page closes and the operator lands on the Home page.

**Why this priority**: This is the business outcome: material physically ends up in the tank in the system's records, and a finished order leaves the open-orders schedule.

**Independent Test**: For an order with 3 lots at a receiving location, select a tank and Confirm. Afterwards all 3 lots show the tank as their location with unchanged quantities, the order shows status Closed and no longer appears in the receiving schedule, and the browser shows the Home page.

**Acceptance Scenarios**:

1. **Given** an order with lots at a receiving location and a selected tank, **When** the operator confirms, **Then** each lot's location becomes the selected tank and its quantity is unchanged.
2. **Given** all lots were moved, **When** the transfer finishes, **Then** the order's status is Closed.
3. **Given** the order was closed, **When** processing ends, **Then** the operator is taken to the Home page and Receive Material is no longer shown.
4. **Given** some of the order's lots are already in the selected tank, **When** the operator confirms, **Then** those lots are left as they are (no duplicate move) and the others are moved.
5. **Given** an order whose received total is below its target quantity, **When** the operator confirms, **Then** the order is still closed: the received total is not compared with the target.

---

### User Story 3 - A failed transfer never silently closes the order (Priority: P2)

If any lot cannot be moved (for example it no longer has a positive quantity at its location, or the system rejects the move), the order is **not** closed and the operator stays on the page with a clear message naming the lots that were not moved. Lots that were moved stay moved. Clicking Confirm again retries only the lots that are not yet in the tank.

**Why this priority**: Closing an order whose material is not where the records say would corrupt inventory and traceability. Failures are rare but must be safe.

**Independent Test**: Make one lot of an order ineligible for transfer (e.g. its quantity at the source is zero), Confirm, and check: the message names that lot, the other lots are in the tank, the order is still open, the page is still shown.

**Acceptance Scenarios**:

1. **Given** one of three lots cannot be moved, **When** the operator confirms, **Then** the two other lots are in the tank, the order keeps its previous status, the page stays open and a message names the lot that failed.
2. **Given** the previous attempt left one lot behind and the problem is fixed, **When** the operator confirms again, **Then** only that lot is moved, the order is closed and the operator goes Home.
3. **Given** the lots were all moved but the order could not be closed, **When** processing ends, **Then** the page stays open with a message saying the lots are in the tank but the order is still open, and confirming again only retries closing the order.

---

### Edge Cases

- **Double click / two sessions**: Confirm clicked twice, or the same order confirmed from two screens at once. The lots are moved and the order closed exactly once; the second attempt does nothing harmful and tells the operator the order is already closed.
- **Order no longer eligible**: the order was closed or put on hold elsewhere while the page was open. Confirm does nothing to the lots and tells the operator to return to the schedule.
- **Tank no longer eligible**: the selected tank was disabled after it was chosen. Nothing is moved; the operator is asked to choose another tank.
- **Lot with nothing left at its location**: a lot already consumed or moved elsewhere by another process is reported as not moved (see User Story 3); it is not moved from some other location.
- **Lots without an order**: lots that were saved with the Order # cleared (feature 007, V10) are not part of the order and are not moved.
- **Unsaved edits**: an Output Lots row being edited in the lot popup at the moment Confirm is clicked. Only lots that are saved count and are moved.
- **Different lots in different places**: each lot is moved from its own current location; lots do not need to share a source location.

## Clarifications

### Session 2026-12-11

- Q: Should a confirmation dialog appear before the transfer and close run? → A: No (B). The click runs immediately.
- Q: Can the order be closed when the received total differs from the target, and what happens to Actual Qty? → A: D. Close whatever the total; leave Actual Qty as it is.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The Confirm button at the bottom of Receive Material MUST be shown only when the selected order has at least one lot listed in Output Lots and a Destination Tank (a storage location, not a folder) is selected; otherwise it MUST be hidden.
- **FR-002**: Confirm's visibility MUST follow changes immediately: adding the first lot, deleting the last lot, selecting a tank or clearing the tank selection.
- **FR-003**: Confirm MUST NOT be clickable while a previous confirmation is still being processed.
- **FR-004**: On confirmation, the system MUST move every lot that belongs to the selected order, at its full current quantity, from its current location to the selected Destination Tank, recording the move as a transfer in the lot history so the lot's traceability shows source, destination, time and user.
- **FR-005**: Lots already located in the selected tank MUST NOT be moved again; lots not linked to the order MUST NOT be moved.
- **FR-006**: After every lot of the order is in the selected tank, the system MUST set the order's status to **Closed**.
- **FR-007**: After the order is closed, the system MUST close the Receive Material page and take the operator to the Home page.
- **FR-008**: If any lot cannot be moved, the system MUST NOT close the order, MUST keep the operator on the page, and MUST show a message naming each lot that was not moved and why in plain words. Lots already moved MUST stay moved.
- **FR-009**: A repeated Confirm after a partial failure MUST only move lots not yet in the tank, then close the order if all are there.
- **FR-010**: Before moving anything, the system MUST check that the order is still open for receiving and the tank is still an eligible destination; if not, nothing is changed and the operator is told what to do.
- **FR-011**: The confirmation MUST be carried out at most once per order, even with double clicks or two sessions confirming the same order.
- **FR-012**: The operator MUST see a clear success indication (e.g. a toast on the Home page or before leaving) stating how many lots were moved to which tank and that the order was closed.
- **FR-013**: The previous Confirm behaviour (receiving the Actual Qty as a new lot and moving it) MUST no longer run from this button.
- **FR-014**: Confirm MUST NOT ask for an additional confirmation; one click starts the process (clarified 2026-12-11, Q1 = B).
- **FR-015**: The order MUST be closed whatever the received total is compared with its target quantity; no comparison, warning or block applies (clarified 2026-12-11, Q2 = D).
- **FR-016**: The Actual Qty field MUST stay on the page unchanged in appearance; it no longer affects Confirm (clarified 2026-12-11, Q2 = D).

### Key Entities

- **Order**: the selected receiving order. Has a number, target quantity and status. Statuses available: Scheduled, Released, In Progress, Hold, Closed. This feature moves it to Closed.
- **Lot (of the order)**: a received quantity with a lot number, linked to the order, located at a storage location (truck or receiving area, or a tank). Shown in Output Lots.
- **Destination Tank**: an eligible storage location in the Bulk Storage area, chosen on the page.
- **Transfer**: a recorded move of a lot's quantity from one location to another, kept in lot history.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: In 100% of tested cases, Confirm is visible exactly when the order has ≥1 lot and a tank is selected, and hidden otherwise.
- **SC-002**: After a successful confirmation, 100% of the order's lots are recorded in the selected tank with the same quantities they had before, and each move appears in the lot's history.
- **SC-003**: After a successful confirmation, the order shows status Closed and no longer appears in the receiving schedule.
- **SC-004**: The operator goes from clicking Confirm to the Home page in under 10 seconds for an order with up to 20 lots.
- **SC-005**: In a forced failure test, the order is never closed while any of its lots remains outside the tank (0 occurrences).
- **SC-006**: Double-clicking Confirm or confirming from two screens results in exactly one transfer per lot and one status change (0 duplicates).

## Assumptions

- "Home" is the start page of the operator's project (the page opened at the project's root address).
- "Lots related to this order" are exactly the lots Output Lots lists for the order (feature 007): Receive lots linked to the order. Their current location is where each lot is now, which may differ from where it was received.
- Each lot is moved with its whole current quantity; splitting a lot between tanks is out of scope.
- All lots of one confirmation go to the single tank selected on the page.
- The Actual Qty field stays on the page as it is but is no longer used by Confirm (Q2 = D). Hiding or reusing it can be a later feature.
- Reopening a Closed order, and undoing a confirmation, are out of scope.
- The operator is signed in; the transfers and status change are recorded under the operator's user.
