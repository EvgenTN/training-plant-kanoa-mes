# Research: Receive Material Due Date

## R1. Why the field shows "Unavailable" today

- **Finding**: The value label `lblScheduleValue` on `training/receiveMaterial` already binds to `view.custom.order.dueDate`. `view.custom.order` comes from one of two places:
  - `params.value.order`, set by the schedule's "Receive" navigation, or
  - `kanoaScripts.custom.ops.receiving.getReceivingOrder(workOrderId)`, called from the view's `onStartup` when no order was passed.

  Both build the order with `_orderSummary(order)`, which returns `workOrderId`, `orderNumber`, `description`, `material`, `itemId`, `targetQty`, `unitName`, `itemUnitId` and `status`, but **not** `dueDate`. The binding therefore always gets `None`, and the transform returns `'Unavailable'`.
- **Consequence**: Changing the binding alone cannot fix it. The due date has to reach `view.custom.order`.

## R2. Where the due date comes from

- **Decision**: Use the production order's `dueDate` from `system.kanoa.order.getProductionOrders`. `_getOrder` already loads this row, and the schedule's own due-date filter in `getScheduledReceivingOrders` reads it as `order.get('dueDate')`.
- **Rationale**: The Receiving Orders Schedule's "Due Date" column (`field: dueDate`) is filled by the schedule view's `getWOData` from `system.kanoa.order.getProductionOrders`. That is the same Kanoa field, so the two screens show one source of truth (FR-002).
- **Alternatives considered**:
  - The schedule entry's `scheduledStart`, which `receiveMaterial` already stores in `custom.scheduledStart`. Rejected: it is the planned start of the schedule block, not the due date. It only equals the due date in the fallback path with no schedule blocks.

## R3. How the due date reaches Receive Material

- **Decision**: Add `'dueDate': order.get('dueDate')` to `_orderSummary` in `KANOA_SCRIPTS/.../custom/ops/receiving/code.py`, and add a dated line to its `Updated:` docstring.
- **Rationale**:
  - It is one additive line in the function that already shapes "operator-safe display fields". A read-only due date is such a field, so this is within the method's documented purpose, and Principle VI does not require renewed approval.
  - It covers both entry paths (navigation from the schedule and the order-id-only fallback) with no extra database call. The order row is already loaded.
  - The order is re-read when the schedule's "Receive" button is pressed. The `onStartup` fallback also reloads it, which satisfies FR-005.
- **Side effect**: `getScheduledReceivingOrders` also uses `_orderSummary`, so its entries gain a `dueDate` key. This is additive: no consumer iterates over keys or breaks on an extra one. The views that read these results in `kanoaCustomCore` and `kanoaMES` only access named keys.
- **Alternatives considered**:
  - Reading the due date in the `receiveMaterial` `onStartup` script through a separate `getProductionOrders` call. Rejected: it adds a second query per open and duplicates the order lookup in the view, and it would need a further branch whenever an order is passed in.
  - Binding the label to a new query. Rejected for the same reason.

## R4. Display format and time zone

- **Decision**: Show the date only, as `MM/dd/yyyy` (the same as the schedule's `MM/DD/YYYY`). The label transform handles three input types:
  - a `java.util.Date`, formatted with `system.date.format(value, 'MM/dd/yyyy')`;
  - a number (epoch milliseconds, which is how Perspective may carry a date through navigation params), converted with `system.date.fromMillis` and then formatted;
  - an ISO-like string, sliced as `MM/DD/YYYY` from `yyyy-MM-dd…`.

  Anything else is shown as text, and `None` or an empty value shows `'Unavailable'` (FR-004).
- **Rationale**: The current transform formats the value with a time (`MM/dd/yyyy HH:mm`) and has no number branch. A date-only display matches the schedule (FR-003).
- **Risk**: The binding transform runs on the Gateway, while the schedule table formats dates in the browser. If the Gateway and browser time zones differ, a midnight due date could show as a different day. On the local stack both use the same zone. Quickstart V3 compares the two screens directly to catch this.

## R5. Caption and component names

- **Decision**: Change `lblScheduleLabel.props.text` from `"Schedule Date"` to `"Due Date"`. Keep the component names `lblScheduleLabel`, `lblScheduleValue` and `flxCntSchedule` unchanged.
- **Rationale**: This is the smallest change, so nothing that references these names (styles, test notes, `domId`) breaks. The 65 px caption width fits "Due Date".
- **Alternatives considered**: Renaming the components to `lblDueDate*`. Rejected as cosmetic churn with no user value.

## R6. Scope boundaries

- `kanoaMES` has its own older copy of `training/receiveMaterial`. It is out of scope, and only the `kanoaCustomCore` view is changed. The shared script change benefits both, because the `kanoaMES` copy would also start receiving `dueDate`.
- No `kanoaAPP` resource is touched.
