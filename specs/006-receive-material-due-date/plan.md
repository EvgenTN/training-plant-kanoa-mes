# Implementation Plan: Receive Material Due Date

**Branch**: `006-receive-material-due-date` (spec folder; work is currently on `main`) | **Date**: 2026-12-11 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `/specs/006-receive-material-due-date/spec.md`

## Summary

On `training/receiveMaterial`, the field captioned "Schedule Date" always shows "Unavailable". Its label already binds to `view.custom.order.dueDate`, but the order summary built by `kanoaScripts.custom.ops.receiving._orderSummary` never includes `dueDate` (research R1).

The fix has two parts:
1. Add `dueDate` to that summary, which is one additive line in `KANOA_SCRIPTS`.
2. On the view, rename the caption to "Due Date" and make the existing value transform show a date only, `MM/dd/yyyy`, to match the schedule's Due Date column.

## Technical Context

**Language/Version**: Jython 2.7 project-library script; Ignition Perspective view JSON with an inline Jython transform (Ignition 8.3.10)

**Primary Dependencies**: KanoaMES 1.15.11 `system.kanoa.order.getProductionOrders`, already used by `_getOrder`

**Storage**: none changed; the value is read from the Kanoa production order

**Testing**: JSON and syntax static checks, plus manual Gateway scenarios in [quickstart.md](./quickstart.md). There is no automated Perspective harness.

**Target Platform**: Perspective session on the local Compose Gateway, project `kanoaCustomCore`. The script lives in the inherited `KANOA_SCRIPTS`.

**Project Type**: Ignition configuration and script change

**Performance Goals**: no extra queries. The due date comes from the order row that is already loaded.

**Constraints**:
- Additive only: no existing key or field changes.
- `kanoaAPP` is not touched.
- Tab indentation.

**Scale/Scope**: 2 files: 1 script line plus a docstring line, and 2 view properties

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| # | Principle | Status | Evidence |
|---|-----------|--------|----------|
| I | Version-controlled Gateway state | ✅ Pass | The edits are to the exported `code.py` and `view.json` in the repository. |
| II | Project boundaries | ✅ Pass | Client logic is in `KANOA_SCRIPTS`, and the view is in `kanoaCustomCore`. `kanoaAPP` is untouched (quickstart S3). |
| III | Jython 2.7 / Ignition API | ✅ Pass | One dict entry and an inline transform in the existing style. The `Updated:` docstring line is added. |
| IV | API-first, idempotent | ✅ Pass | The value is read through `system.kanoa.order.getProductionOrders`, which is the existing call. There are no writes. |
| V | Verifiable, observable | ✅ Pass | Static checks S1–S4 and Gateway scenarios V1–V8. No mutating code, so no new logging is needed. |
| VI | Kanoa-first | ✅ Pass | No new component or method. `_orderSummary` is an existing, approved custom method. Its documented purpose is to "shape a production order into operator-safe display fields", and a read-only due date is such a field, so this is not an extension beyond its purpose (R3). The label is existing view configuration. Native evaluation: the Kanoa order APIs provide `dueDate`, and no native Kanoa view provides this receiving header. |

Post-design re-check: unchanged, all pass. No Complexity Tracking entries.

## Project Structure

### Documentation (this feature)

```text
specs/006-receive-material-due-date/
├── spec.md
├── plan.md              # this file
├── research.md          # R1–R6
├── data-model.md
├── quickstart.md        # S1–S4, V1–V8
├── contracts/order-summary-and-label.md
└── checklists/requirements.md
```

### Source Code (repository root)

```text
services/ignition/projects/
├── KANOA_SCRIPTS/ignition/script-python/kanoaScripts/custom/ops/receiving/code.py   # _orderSummary: + dueDate
└── kanoaCustomCore/com.inductiveautomation.perspective/views/training/receiveMaterial/view.json
        # flxCntSchedule/lblScheduleLabel.props.text  -> "Due Date"
        # flxCntSchedule/lblScheduleValue text transform -> date-only, adds a number branch
```

**Structure Decision**: Change only the two files above. The `kanoaMES` copy of the view and the schedule views are not edited.

## Implementation outline (per file)

1. **`receiving/code.py`, `_orderSummary`**: add `'dueDate': order.get('dueDate')` to the returned dict, and add `2026-12-11: Added dueDate for the Receive Material header.` under `Updated:`.
2. **`receiveMaterial/view.json`**:
   - Change `lblScheduleLabel.props.text` to `"Due Date"`.
   - Replace the `lblScheduleValue` transform `code` with the date-only version defined in [contracts](./contracts/order-summary-and-label.md) C2.
   - Edit with the round-trip serializer (sorted keys, 2-space indent, Gson escapes, no trailing newline). The view already has uncommitted user edits, which must be preserved.
3. Reload the Gateway project, then run the quickstart.

## Risks

- **Time-zone day shift** (R4): mitigated by checking the date against the schedule in quickstart V3.
- **`dueDate` type after Perspective navigation** (a Date, epoch milliseconds or a string): the transform handles all three.
- **Uncommitted edits already in `receiveMaterial/view.json`**: they are kept, because only the two properties are edited.

## Complexity Tracking

None.
