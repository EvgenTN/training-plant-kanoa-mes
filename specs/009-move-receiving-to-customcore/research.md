# Research: 009 Move Receiving Scripts to Kanoa Custom Core

All facts below were checked against the repository on 2026-12-14.

## R1. Where the module lives and who calls it

- Module: `services/ignition/projects/KANOA_SCRIPTS/ignition/script-python/kanoaScripts/custom/ops/receiving/` (`code.py`, 1,147 lines; `resource.json`, scope `A`).
- Public functions (11, of which 9 are called from views): `getLogger`, `getReceivingConfiguration`, `getScheduledReceivingOrders`, `getReceivingOrder`, `getReceivingAssets`, `getReceivedQtyForOrder`, `checkReceiptAttempt`, `receiveOrder`, `getPendingTransfers`, `retryTransfer`, `confirmOrderReceipt`. (`getReceivingConfiguration` and `checkReceiptAttempt` are public but called only inside the module.)
- The module never refers to its own package path. It calls only `system.*` and `system.kanoa.*`. Moving it needs no change inside `code.py` other than the logger name (R5).
- Callers are Perspective view scripts only. There are no gateway events, message handlers, WebDev resources, tag scripts or other script modules that call it.

| Project | View | Lines with the old path |
|---|---|---|
| kanoaCustomCore | `training/pendingTransfers` | 3 |
| kanoaCustomCore | `training/receiveMaterial` | 2 |
| kanoaCustomCore | `training/receivingOrdersSchedule` | 1 |
| kanoaCustomCore | `training/receivingOrdersSchedule_ai_old` | 4 |
| kanoaCustomCore | `views/receivingOrdersSchedule` | 1 |
| kanoaMES | `training/pendingTransfers`, `training/receiveMaterial`, `training/receivingOrdersSchedule`, `training/receivingOrdersSchedule_ai_old` | deleted (R4) |

- References to the module are always the full dotted path. There are no aliases such as `ops = kanoaScripts.custom.ops`, so a literal prefix replacement covers every call.
- `kanoaCustomCore` also calls `kanoaScripts.custom.ops.erp` twice. That is a separate module and stays unchanged (FR-010).

## R2. Target location and package layout

**Decision**: `services/ignition/projects/kanoaCustomCore/ignition/script-python/custom/ops/receiving/code.py` and its `resource.json`. Callers use `custom.ops.receiving.<function>`.

**Rationale**:
- This follows the spec decision (Q1 → B).
- Ignition 8.3 exports package folders as plain directories. Only the leaf module has a `resource.json`, which is how `KANOA_SCRIPTS/.../kanoaScripts/custom/ops/` is laid out. `kanoaCustomCore` has no `ignition/script-python` folder yet. Creating it is enough for the gateway to load the new library on a project scan or restart.
- Use `git mv` so the file keeps its history.
- Keep `resource.json` as is: scope `A`, `hintScope 2`, `overridable: true`.

**Name-clash check**: no project in the inheritance chain (`KANOA_SCRIPTS` → `kanoaAPP` → `kanoaCustomCore` → `kanoaCustom`) has a top-level script package called `custom`. `KANOA_SCRIPTS` only has `kanoaScripts`. No script in these projects binds a local variable named `custom`. Perspective's `self.custom` and `self.view.custom` are attribute accesses and cannot shadow the package.

**Alternatives considered**: keeping `kanoaScripts.custom.ops.receiving` inside `kanoaCustomCore`, which shadows the parent path. The user rejected this (Q1).

## R3. Who can reach the module after the move

- `kanoaCustom` inherits `kanoaCustomCore`, so it reaches the module. This is the session where the receiving screens run (same runtime as plan 008).
- `kanoaMES`, `kanoaTablet`, `kanoaMobile` and `kanoaMarquee` inherit `kanoaAPP` and can no longer reach the module. That is intended.
- Locks: `_orderLocks` is module-level state. Ignition already gives each project its own copy of a script module, so locks were already per project and stay that way. A gateway restart or project reload clears them, which is the existing behavior.

## R4. `kanoaMES` training copies and related resources

**Decision**: delete the whole `kanoaMES/.../views/training/` folder:
- `pendingTransfers`, `receiveMaterial`, `receivingOrdersSchedule`, `receivingOrdersSchedule_ai_old`: decided in the spec (Q2 → A).
- `receiveMaterialSections/orderInformation` and `receiveMaterialSections/operatorInputs`: these do not call the module, but only the deleted `kanoaMES/training/receiveMaterial` embeds them. Keeping them would leave orphaned copies. Nothing in `kanoaCustomCore` or `kanoaCustom` uses them.

**Related finding**: `kanoaMES` overrides the vendor `kanoa/core/dbp/widgets/welcomeWidget` (commit 0bec284). The override adds a "Receiving" link that opens `training/receivingOrdersSchedule`. Once the training views are deleted, that link would open a missing view.

**Decision**: move the override from `kanoaMES` to `kanoaCustomCore`, at the same path, with the same content.
- `kanoaMES` falls back to the vendor widget from `kanoaAPP`.
- `kanoaCustom` gets the Receiving entry point, next to the screens it opens.
- This is the only operator-visible change: the Receiving link moves from the `kanoaMES` home to the `kanoaCustom` home.

**Alternatives considered**:
- Keep the override in `kanoaMES`: rejected, because its link would be broken.
- Delete the override without moving it: rejected, because it removes the only Receiving entry point a teammate added.

## R5. Logger name

**Decision**: rename `system.util.getLogger('kanoaScripts.receiving')` to `getLogger('custom.ops.receiving')` so the name matches the module path. Record the rename in the PR and in the quickstart (FR-008).

**Alternatives considered**: keeping the old name. Rejected, because it points readers to a package that no longer contains the module.

## R6. Leftover views in `kanoaCustomCore` (FR-006)

- `training/receivingOrdersSchedule_ai_old` (from commit 58a1443) and `views/receivingOrdersSchedule` (from commit fc5a12d): no page, view, navigation script or embedded view refers to either.

**Decision**: update both to the new path. Do not delete them. They belong to their authors' ongoing work, and deleting them is out of scope for a relocation. The path update keeps them working if anyone opens them. Clean them up later in a separate change.

## R7. Constitution amendment (FR-009)

**Current text**:
- Principle II calls `KANOA_SCRIPTS` the home for "reusable and client-specific scripts".
- Principle VI says approved custom code "MUST live in `KANOA_SCRIPTS` unless it is strictly project-local".
- Workflow step 3 says the same.

**Decision**: amend the constitution from 1.1.0 to **1.2.0** (MINOR: materially changed guidance, no principle removed).
- **II**: `KANOA_SCRIPTS` holds reusable scripts, plus the vendor-provided `kanoaScripts.custom.*` hook modules that Kanoa calls, which are customized in place. New client-specific modules and views go in `kanoaCustomCore`, which `kanoaCustom` inherits. Add `kanoaCustom` to the list of runnable projects.
- **VI**: approved custom code "MUST live in `kanoaCustomCore` unless it customizes a vendor-provided hook in `KANOA_SCRIPTS`".
- **Workflow step 3**: same wording.
- Update the Sync Impact Report, version line and Last Amended date.

**Rationale**:
- The `KANOA_SCRIPTS` project description says its scripts are "to be customized for the client implementation". The `custom/stubs`, `erp` and `asset` modules there are vendor hooks (vendor actor in `lastModification`). The amendment keeps those hooks valid and moves only new client modules.
- This is why it counts as MINOR and not MAJOR: no existing resource becomes non-compliant.

**Alternatives considered**: a one-time documented exception recorded only in this plan. Rejected, because the user's goal is a standing rule for custom code.

## R8. Verification method

Use the same approach as 008:
- Static checks: JSON parse, Jython 2.7 compile of `code.py`, and a grep that finds no old path.
- Gateway load check: the module appears in `kanoaCustom` and the gateway log shows no script errors.
- Manual Perspective regression of the receiving flows in `kanoaCustom`.

No automated Ignition test harness exists.
