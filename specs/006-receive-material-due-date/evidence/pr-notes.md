# PR notes: Receive Material Due Date

## Summary
- The Receive Material header field "Schedule Date" is renamed to **"Due Date"**. It now shows the production order's due date (`MM/dd/yyyy`), or "Unavailable" when there is none.
- Root cause: `kanoaScripts.custom.ops.receiving._orderSummary` never included `dueDate`, so the label's binding to `view.custom.order.dueDate` was always `None`.
- `_orderSummary` gains `'dueDate': order.get('dueDate')`. The change is additive: `getScheduledReceivingOrders` entries now also carry `dueDate`, and no consumer is affected.
- The label transform shifts the Gateway (UTC) date into the session time zone with the native `system.kanoa.date.getClientOffsetMinsFromGateway(self.session.props.device.timezone.id, …)`, the same pattern as the vendor `workOrderEvent` view. This keeps the date the same as the schedule's browser-rendered Due Date column. Due dates are stored at 22:00 UTC, which is midnight in UTC+2.
- `kanoaAPP` is untouched. Constitution VI: no new component or method; it extends an existing method within its documented purpose.

## Testing
- Static: see `evidence/static-checks.md`. JSON is valid; both scripts compile with the Gateway's Jython 2.7.4; structural diff shows exactly 2 view properties changed; `kanoaAPP` diff is empty.
- Gateway: quickstart V1–V8. See `evidence/quickstart-results.md` (pending the user's Perspective run).
