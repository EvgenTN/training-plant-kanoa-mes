# Feature Specification: Move Receiving Scripts to Kanoa Custom Core

**Feature Branch**: `009-move-receiving-to-customcore`

**Created**: 2026-12-14

**Status**: Draft

## Clarifications

### Session 2026-12-14

- Q: Which name should the module have in kanoaCustomCore? → A: A new client-specific path, `custom.ops.receiving`, with every caller updated.
- Q: What happens to the kanoaMES copies of the training views? → A: Delete them; the kanoaCustomCore copies replace them.

**Input**: User description: "there is folder receiving in kanoaScripts/custom/ops/receiving. It was added to KanoaScripts. But as it's custom script the goal is to move it to KanoaCustomCore project."

## Context

The bulk receiving feature (features 001–008) put its business logic in a script module in the
shared `KANOA_SCRIPTS` project (`kanoaScripts/custom/ops/receiving`). This module is
client-specific to the Training Plant: it handles scheduled receiving orders, receiving a truck
into a lot, pending transfers to tanks, retrying a transfer, and confirming receipt and closing the
order. The operator screens that call it already live in `kanoaCustomCore` and run in `kanoaCustom`,
which inherits from `kanoaCustomCore`.

`KANOA_SCRIPTS` is the shared base that every Kanoa project inherits, including the vendor-managed
`kanoaAPP` and the runnable `kanoaMES`, `kanoaTablet`, `kanoaMobile` and `kanoaMarquee`. Keeping
Training Plant logic there puts client code into every project. The goal is to move the module into
`kanoaCustomCore`, next to the screens that use it, so the shared base only holds what is meant to
be shared.

This is a relocation. No operator-visible behavior changes.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Operators keep receiving material without any change (Priority: P1)

An operator uses the receiving screens in the `kanoaCustom` session: Receiving Orders Schedule,
Receive Material, Pending Transfers, and Confirm Receipt. After the move, every screen loads the
same data and every action gives the same result as before.

**Why this priority**: Receiving is the only operator workflow this project delivers. A relocation
that breaks it has no value.

**Independent Test**: Run the existing receiving acceptance scenarios from features 001–008 in the
`kanoaCustom` session after the move and compare the results with the same scenarios run before
the move.

**Acceptance Scenarios**:

1. **Given** scheduled receiving orders exist in the selected date range, **When** the operator opens the Receiving Orders Schedule, **Then** the same orders, due dates, statuses and received quantities appear as before the move.
2. **Given** an open receiving order, a truck and a tank, **When** the operator receives a quantity, **Then** a lot is created and moved to the tank exactly as before, and the order's received quantity updates.
3. **Given** a lot whose transfer to a tank failed, **When** the operator opens Pending Transfers and retries, **Then** the lot moves to the chosen tank as before.
4. **Given** an order with received lots, **When** the operator confirms receipt, **Then** the lots are transferred to the tank and the order closes as before.
5. **Given** an invalid action (for example, receiving into an order that is already closed), **When** the operator submits it, **Then** the same validation message appears as before.

---

### User Story 2 - Client logic lives only in the client project (Priority: P2)

A developer or reviewer looks at the shared `KANOA_SCRIPTS` project and finds no Training Plant
receiving logic in it. The receiving logic exists in exactly one place, `kanoaCustomCore`.

**Why this priority**: This is the reason for the change. It keeps the shared base clean, avoids
conflicts when the Kanoa scripts project is updated, and makes the custom code easy to find.

**Independent Test**: Inspect the repository: the receiving module is gone from `KANOA_SCRIPTS`,
exists once in `kanoaCustomCore`, and no other copy of it exists.

**Acceptance Scenarios**:

1. **Given** the move is complete, **When** a reviewer lists the scripts in `KANOA_SCRIPTS`, **Then** there is no receiving module under `custom/ops`.
2. **Given** the move is complete, **When** a reviewer searches the repository for the receiving functions' definitions, **Then** each is defined exactly once, in `kanoaCustomCore`.
3. **Given** a clean checkout, **When** the local stack starts, **Then** the gateway loads `kanoaCustomCore` with the receiving module and reports no script errors for it.

---

### User Story 3 - No screen is left pointing to the old location (Priority: P3)

Every view, script and event that calls the receiving logic points to its new location. No
caller anywhere in the repository still refers to the old one.

**Why this priority**: Callers left on the old location would fail only when an operator opens that
screen or presses that button, which is easy to miss in testing.

**Independent Test**: Search the repository for references to the old module location and find
none. Open every caller view and exercise its buttons without script errors.

**Acceptance Scenarios**:

1. **Given** the move is complete, **When** the repository is searched for the old path `kanoaScripts.custom.ops.receiving`, **Then** no resource refers to it.
2. **Given** the move is complete, **When** each receiving view is opened in a session, **Then** no "module not found" or "attribute not found" error appears in the gateway or session logs.

---

### Edge Cases

- `kanoaMES` holds older copies of the training views (`training/pendingTransfers`, `training/receiveMaterial`, `training/receivingOrdersSchedule`, `training/receivingOrdersSchedule_ai_old`). They also call the receiving module. `kanoaMES` does not inherit from `kanoaCustomCore`, so they could not reach the module after the move. They are deleted (FR-005).
- `kanoaCustomCore` also holds leftover views that call the module: `training/receivingOrdersSchedule_ai_old` and `views/receivingOrdersSchedule`. They must either keep working or be removed on purpose.
- Locks taken during a receive or transfer are held in gateway memory under names that include the module's identity. A receive in progress while the project reloads must not leave a lock behind that blocks the next receive.
- The module writes to a gateway log named after its old location. Operations staff may filter logs by that name.
- `kanoaCustom` is currently the only project that inherits from `kanoaCustomCore`. Any future runnable project that needs receiving must inherit from `kanoaCustomCore`.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: The receiving module MUST be removed from `KANOA_SCRIPTS` and placed in `kanoaCustomCore`, with all its current functions and the same results for the same inputs.
- **FR-002**: The receiving module MUST be reachable from `kanoaCustomCore` and from every project that inherits from it, which today is `kanoaCustom`.
- **FR-003**: The module MUST be reachable under the new client-specific path `custom.ops.receiving` in `kanoaCustomCore`. It MUST NOT keep the `kanoaScripts` name, so it no longer looks like shared Kanoa script code.
- **FR-004**: Every caller in `kanoaCustomCore` MUST point to the module's new location. No resource in the repository may refer to a location where the module no longer exists.
- **FR-005**: The `kanoaMES` copies of the training views that call the receiving module (`training/pendingTransfers`, `training/receiveMaterial`, `training/receivingOrdersSchedule`, `training/receivingOrdersSchedule_ai_old`) MUST be deleted, because the copies in `kanoaCustomCore` replace them.
- **FR-006**: The leftover views in `kanoaCustomCore` (`training/receivingOrdersSchedule_ai_old` and `views/receivingOrdersSchedule`) MUST either be updated to the new location or deleted. The plan MUST state which, for each view.
- **FR-007**: The behavior of every receiving screen in the `kanoaCustom` session MUST be the same as before the move, as shown by the acceptance scenarios in User Story 1.
- **FR-008**: The module's gateway log entries MUST stay easy to find. If the logger name changes, the new name MUST be recorded in the feature notes.
- **FR-009**: The project constitution currently says client-specific scripts belong in `KANOA_SCRIPTS` (Principles II and VI). It MUST be amended to name `kanoaCustomCore` as the home for client-specific scripts and views, so the move complies with it and later features follow the same rule.
- **FR-010**: Other contents of `KANOA_SCRIPTS/kanoaScripts/custom` (asset, erp, erpExamples, import, items, lots, quality, stubs) MUST NOT change in this feature.
- **FR-011**: The vendor-managed project `kanoaAPP` MUST NOT be edited.
- **FR-012**: The change MUST be committed as exported project files, so a clean checkout reproduces it without manual Designer steps.

### Key Entities

- **Receiving module**: The Training Plant's receiving business logic: order schedule lookups, receiving into lots, pending and retried transfers, receipt confirmation and order closing. It has nine public operations used by screens and several internal helpers.
- **Shared scripts project (`KANOA_SCRIPTS`)**: The base project all Kanoa projects inherit from. It should hold only logic meant to be shared.
- **Client core project (`kanoaCustomCore`)**: The inheritable project for Training Plant scripts and views. It is the new home of the receiving module.
- **Caller**: A view, component, event or script that runs a receiving operation.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: 100% of the receiving acceptance scenarios from features 001–008 pass in the `kanoaCustom` session after the move, with the same results as before it.
- **SC-002**: Zero references to the old path `kanoaScripts.custom.ops.receiving` remain in the repository.
- **SC-003**: Each receiving operation is defined in exactly one place in the repository.
- **SC-004**: The shared scripts project contains zero Training Plant receiving logic.
- **SC-005**: After a clean start of the local stack, the gateway logs show zero script load errors for the receiving module and zero errors when every receiving view is opened.

## Assumptions

- The `kanoaCustom` session is the runtime for the receiving screens. Plan 008 already used it, and it inherits from `kanoaCustomCore`.
- The `kanoaMES` training views are older copies left from earlier features. Operators do not use them.
- No gateway event scripts, message handlers, WebDev endpoints or scheduled scripts call the receiving module. The only callers found are Perspective views.
- The hashed files under `services/ignition/projects/.resources/` are not tracked by git and need no change.
- This is a pure relocation. Removing or refactoring the custom logic itself in favor of native Kanoa functions (Principle VI) is out of scope.
- Receiving actions are not run during the switch-over. In-flight locks only need to be cleared by a gateway or project restart.
