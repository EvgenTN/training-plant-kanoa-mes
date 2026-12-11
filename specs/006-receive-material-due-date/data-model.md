# Data Model: Receive Material Due Date

No storage changes. One read-only field is added to an existing in-memory structure.

## Production Order (Kanoa, unchanged)

The row returned by `system.kanoa.order.getProductionOrders({'workOrderId': id, 'ignoreActualQty': True})`.

| Field | Type | Notes |
|-------|------|-------|
| `workOrderId` | int | Stable key |
| `workOrderName` | str | Shown as Order # |
| `dueDate` | Date or null | **Source of truth** for both screens |

## Receiving order summary (`_orderSummary` result) — changed

The dict returned in `getReceivingOrder(...)['data']['order']` and in each `getScheduledReceivingOrders(...)['data']['orders'][i]`.

| Key | Source | Change |
|-----|--------|--------|
| `workOrderId`, `orderNumber`, `description`, `material`, `itemId`, `targetQty`, `unitName`, `itemUnitId`, `status` | order row | unchanged |
| `dueDate` | `order.get('dueDate')` | **added**. Date or `None`, passed through as is |

Validation: none. The value is display-only. A `None` value is valid and shows as "Unavailable".

## Receive Material view state — unchanged shape

`view.custom.order` holds the summary above, so it now includes `dueDate`. No new custom properties are added.
