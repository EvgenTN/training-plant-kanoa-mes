# Static checks (2026-12-11)

| # | Check | Result |
|---|-------|--------|
| S1 | JSON parse of LOE and `receiveMaterial` `view.json` | PASS |
| S2 | Gateway Jython (`jython-ia-2.7.4.0.jar`, `-S`) compile of the changed scripts, each wrapped in a function: `custom.outputLotEvents.data` transform, `saveLotOperation`, the `sendOutputLotEvent` handler, `btnEditLotEvent.onActionPerformed` | PASS (4/4) |
| S3 | `git diff -- services/ignition/projects/kanoaAPP` | PASS (0 lines) |
| S4 | Structural diff against `scratchpad/baseline007` | PASS: only the contract elements (see below) |
| — | `ignjson` round trip of both views before editing | PASS (byte-identical) |

## S4 detail

**LOE**:
- ADD `params.workOrderId`
- ADD `propConfig.params.workOrderId`
- ADD `outputLotEvents.data` struct key `workOrderId`
- CHG the `outputLotEvents.data` transform
- CHG `btnEditLotEvent` (`flxOutputLots/flxActions`) script
- CHG `customMethods[0]` (`saveLotOperation`)
- CHG `messageHandlers[1]` (`sendOutputLotEvent`)

**RM**: on the embedded LOE (`root/children[7]`), ADD `props.params.workOrderId` and its binding to `view.custom.order.workOrderId`.

## T010: Delete needs no change

`flxOutputLots/flxActions/btnDeleteLotEvent` calls `system.kanoa.lot.deleteLotEvent(lotEventId, userId)` and then `refreshBinding('custom.outputLotEvents.data')`. It works on a lot event of any lot operation event, so it is left unchanged.
