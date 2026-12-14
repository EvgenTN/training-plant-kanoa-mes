# Data Model: 009 Move Receiving Scripts to Kanoa Custom Core

This feature changes no data: no tables, Kanoa records, tags or seed data. The "entities" here are
project resources and where they live.

## Project inheritance (unchanged)

```text
KANOA_SCRIPTS (inheritable, shared)
└── kanoaAPP (vendor, do not edit)
    ├── kanoaCustomCore (inheritable, client core)   ← new home of the receiving module
    │   └── kanoaCustom (runnable; receiving runtime)
    ├── kanoaMES (runnable)                           ← training copies removed
    ├── kanoaTablet, kanoaMobile, kanoaMarquee (runnable)
```

## Resource moves

| Resource | Before | After |
|---|---|---|
| Receiving module | `KANOA_SCRIPTS/ignition/script-python/kanoaScripts/custom/ops/receiving/` | `kanoaCustomCore/ignition/script-python/custom/ops/receiving/` |
| Script path for callers | `kanoaScripts.custom.ops.receiving` | `custom.ops.receiving` |
| Logger name | `kanoaScripts.receiving` | `custom.ops.receiving` |
| Welcome widget override (Receiving link) | `kanoaMES/.../views/kanoa/core/dbp/widgets/welcomeWidget/` | `kanoaCustomCore/.../views/kanoa/core/dbp/widgets/welcomeWidget/` |
| kanoaMES training views (6 views) | `kanoaMES/.../views/training/` | deleted |

## Updated callers (path only)

- `kanoaCustomCore/.../views/training/pendingTransfers/view.json`
- `kanoaCustomCore/.../views/training/receiveMaterial/view.json`
- `kanoaCustomCore/.../views/training/receivingOrdersSchedule/view.json`
- `kanoaCustomCore/.../views/training/receivingOrdersSchedule_ai_old/view.json`
- `kanoaCustomCore/.../views/views/receivingOrdersSchedule/view.json`

## Invariants

- Each receiving function is defined exactly once, in `kanoaCustomCore`.
- No resource in the repository refers to `kanoaScripts.custom.ops.receiving`.
- The other `KANOA_SCRIPTS/.../kanoaScripts/custom/*` modules and everything in `kanoaAPP` stay byte-for-byte unchanged.
- The module's function signatures, return structure (`makeResult`: `status`, `message`, `data`) and messages stay unchanged. See [contracts/receiving-module.md](contracts/receiving-module.md).
