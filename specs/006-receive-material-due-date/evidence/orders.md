# Test orders (read-only lookup, 2026-12-11)

Source: `mes.vwWorkOrder`, status in (Scheduled, In Progress). The raw `dueDate` values are as stored. The Gateway JVM runs in UTC.

| workOrderId | Order # | Status | dueDate (stored, UTC) | Expected on screen for a UTC+2 browser |
|---|---|---|---|---|
| 1 | 0001 | Scheduled | 2026-11-16 22:00 | 11/17/2026 |
| 2 | Rcv01 | Scheduled | 2026-12-14 22:00 | 12/15/2026 |

- Only **2** eligible orders exist, and quickstart V2 asks for 3. A third order with a different due date, and one with no due date (V4), would have to be created in the Kanoa order editor if those scenarios are needed.
- Both due dates are stored at 22:00 UTC, which is midnight local time in UTC+2. This is the exact case that risk R4 describes. The label therefore applies the session time-zone offset through `system.kanoa.date.getClientOffsetMinsFromGateway`, which is the pattern the vendor `kanoa/cmms/events/workOrderEvent` uses for `dueDate`.
