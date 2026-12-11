# Contracts: Receive Material Due Date

## C1. `kanoaScripts.custom.ops.receiving` order summary

Applies to `getReceivingOrder(workOrderId)` and `getScheduledReceivingOrders(startDate, endDate)`. Their result envelope (`status`, `message`, `data`) is unchanged.

The order dict gains one key:

```text
dueDate : java.util.Date | None   # Kanoa production order due date, unmodified
```

Guarantees:
- **Additive only**: every existing key keeps its name, value and meaning.
- **Read-only**: nothing in this module writes `dueDate`.
- **Fresh on each call**: the value comes from the row loaded by `_getOrder` in the same call. It is never cached.

## C2. `training/receiveMaterial` order header (kanoaCustomCore)

| Element | Before | After |
|---------|--------|-------|
| `flxCntSchedule/lblScheduleLabel` `props.text` | `Schedule Date` | `Due Date` |
| `flxCntSchedule/lblScheduleValue` `props.text` binding path | `view.custom.order.dueDate` | unchanged |
| …transform output | `MM/dd/yyyy HH:mm`, or `Unavailable` | `MM/dd/yyyy`, or `Unavailable` |

How the transform handles each input:

| Input `value` | Output |
|---------------|--------|
| `None` or empty string | `Unavailable` |
| `java.util.Date` | `system.date.format(value, 'MM/dd/yyyy')` |
| int or long (epoch ms) | `system.date.format(system.date.fromMillis(value), 'MM/dd/yyyy')` |
| string starting `yyyy-MM-dd` | `MM/DD/YYYY` taken from the string |
| any other string | the trimmed string |
| a value that raises an error while formatting | `unicode(value)` |

No other property, binding or script on the view changes.
