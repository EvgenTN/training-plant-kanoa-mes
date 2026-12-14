# Implementation Plan: Move Receiving Scripts to Kanoa Custom Core

**Branch**: `009-move-receiving-to-customcore` | **Date**: 2026-12-14 | **Spec**: [spec.md](spec.md)
**Input**: Feature specification from `specs/009-move-receiving-to-customcore/spec.md`

## Summary

Move the Training Plant receiving module out of the shared `KANOA_SCRIPTS` project into
`kanoaCustomCore`, under the new path `custom.ops.receiving`. The plan has six parts:

- **Move the module**: use `git mv` so its history is kept.
- **Rename the logger**: the only change inside `code.py`.
- **Update callers**: change the path in the 5 `kanoaCustomCore` views that call the module (literal prefix replace).
- **Delete the `kanoaMES` training copies**: the whole `training/` folder.
- **Move the welcome-widget override**: from `kanoaMES` to `kanoaCustomCore`. It holds the Receiving link, which then opens a view that exists.
- **Amend the constitution (1.1.0 → 1.2.0)**: name `kanoaCustomCore` as the home for new client-specific code.

Receiving behavior in the `kanoaCustom` session does not change.

## Technical Context

**Language/Version**: Jython 2.7 (Ignition 8.3.10), Perspective view JSON
**Primary Dependencies**: Ignition project inheritance and the project script library. The module's own calls to KanoaMES 1.15.11 `system.kanoa.*` do not change.
**Storage**: N/A (no data or schema change)
**Testing**: static checks (grep guards, JSON parse, Jython compile, diff guards), a Gateway load check, and a manual Perspective regression against a before-snapshot. See [quickstart.md](quickstart.md).
**Target Platform**: local Ignition Gateway (Podman); Perspective session in project `kanoaCustom` (inherits `kanoaCustomCore`)
**Project Type**: Ignition project resources (script library and view relocation)
**Performance Goals**: N/A (the code is not changed)
**Constraints**: no edits to `kanoaAPP` or the other `kanoaScripts.custom.*` modules; signatures and messages stay the same; commit the files as the Gateway exports them
**Scale/Scope**: 1 module moved, 5 views edited, 6 `kanoaMES` views deleted, 1 widget override moved, 1 constitution amendment

## Constitution Check

*Checked before Phase 0 and again after Phase 1.*

| Principle | Status | Notes |
|---|---|---|
| I. Version-controlled state | ✅ | Repository files only. The Gateway reloads them on restart or scan. |
| II. Project boundaries | ⚠️ → ✅ | The current text puts client scripts in `KANOA_SCRIPTS`. Amendment 1.2.0 (R7) ships in the same PR and names `kanoaCustomCore`. `kanoaAPP` is untouched. Deleting the `kanoaMES` training copies removes the duplicates the principle forbids. |
| III. Jython 2.7 | ✅ | Only the logger string changes in the code; `code.py` is compiled again. |
| IV. API-first, idempotent | ✅ | No logic change. All calls still go through `system.kanoa.*`. |
| V. Verifiable, observable | ✅ | Quickstart S1–S10, G1–G3, P1–P8. The named logger is kept, renamed to `custom.ops.receiving`. |
| VI. Kanoa-first | ✅ | No new component or method. The existing approved module is relocated. The location clause ("MUST live in `KANOA_SCRIPTS`") is amended in the same PR (R7). |

**Gate result**: PASS, provided the constitution amendment is in the same PR and a maintainer
approves it (Governance). There are no unjustified violations, so Complexity Tracking is empty.

**Post-design re-check (after Phase 1)**: PASS. The design adds no new code paths. The one
operator-visible change is that the Receiving link moves from the `kanoaMES` home to the
`kanoaCustom` home (R4).

## Project Structure

### Documentation (this feature)

```text
specs/009-move-receiving-to-customcore/
├── spec.md
├── plan.md                       # this file
├── research.md                   # R1–R8
├── data-model.md                 # resource moves and invariants
├── quickstart.md                 # S/G/P validation
├── contracts/receiving-module.md # module contract (path change only)
├── checklists/requirements.md
└── tasks.md                      # /speckit-tasks
```

### Source Code (repository root)

```text
.specify/memory/constitution.md                                   # amend II, VI, workflow 3 → 1.2.0

services/ignition/projects/
├── KANOA_SCRIPTS/ignition/script-python/kanoaScripts/custom/ops/
│   └── receiving/                                                # REMOVED (git mv ↓)
├── kanoaCustomCore/
│   ├── ignition/script-python/custom/ops/receiving/              # NEW location
│   │   ├── code.py                                               # logger name only
│   │   └── resource.json
│   └── com.inductiveautomation.perspective/views/
│       ├── kanoa/core/dbp/widgets/welcomeWidget/                 # MOVED from kanoaMES
│       ├── training/pendingTransfers/view.json                   # path update
│       ├── training/receiveMaterial/view.json                    # path update
│       ├── training/receivingOrdersSchedule/view.json            # path update
│       ├── training/receivingOrdersSchedule_ai_old/view.json     # path update
│       └── views/receivingOrdersSchedule/view.json               # path update
└── kanoaMES/com.inductiveautomation.perspective/views/
    ├── training/                                                 # DELETED (6 views)
    └── kanoa/core/dbp/widgets/welcomeWidget/                     # MOVED to kanoaCustomCore
```

**Structure Decision**: these are Ignition project resources. The script library goes under
`kanoaCustomCore/ignition/script-python/`. The package folders `custom/` and `custom/ops/` are
plain directories, the same as in `KANOA_SCRIPTS`.

## Implementation Approach

1. **Baseline**: create branch `009-move-receiving-to-customcore`. Record `evidence/before.md` (quickstart prerequisites).
2. **Amend the constitution**: apply the R7 changes and bump to 1.2.0.
3. **Move the module**: `git mv` the `receiving/` folder to `kanoaCustomCore/ignition/script-python/custom/ops/receiving/`, then change the logger string.
4. **Update callers**: in the 5 `kanoaCustomCore` view files, replace the literal `kanoaScripts.custom.ops.receiving` with `custom.ops.receiving`. Leave the JSON escaping untouched, then check that each file still parses.
5. **Clean up `kanoaMES`**:
   - Delete `kanoaMES/.../views/training/`.
   - `git mv` the `welcomeWidget` override folder to the same path under `kanoaCustomCore`.
6. **Run the static checks**: S1–S10.
7. **Reload the Gateway** (ask first), then run G1–G3 and P1–P8. Record `evidence/after.md`.

## Risks

| Risk | Mitigation |
|---|---|
| A caller is missed and fails only at runtime | S1 grep guard across `services/`; P1–P8 open every caller view |
| The Gateway keeps a stale copy of the old module | Restart the Gateway, not only a project scan, before G/P checks |
| The `custom` top-level name clashes with a future vendor package | No clash today (R2). Re-check on KanoaMES upgrades. |
| Someone relies on the `kanoaMES` Receiving link | Called out in the PR description. The link now lives in `kanoaCustom`. |

## Complexity Tracking

No violations need justification.
