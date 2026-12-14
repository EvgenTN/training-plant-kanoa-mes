# Quickstart / Validation: 009

## Prerequisites

- Before the change: on `main`, with the stack running, run the Perspective scenarios below in the `kanoaCustom` session. Note the results in `evidence/before.md`: orders listed, received quantities, pending transfers.
- Test data: the same as feature 008. Order **0001** is Scheduled and has no lots. Use a second order that is still open for the receive and confirm scenarios, because Confirm closes the order.
- After the change: restart the Gateway (ask first), or wait for the project scan, so it reloads `KANOA_SCRIPTS` and `kanoaCustomCore`.

## Static checks (no Gateway)

| # | Check | Expected |
|---|---|---|
| S1 | `grep -rn "kanoaScripts.custom.ops.receiving" services/` | no matches |
| S2 | `grep -rn "kanoaScripts.receiving" services/` | no matches (the logger was renamed) |
| S3 | `KANOA_SCRIPTS/.../kanoaScripts/custom/ops/receiving` exists | no |
| S4 | `kanoaCustomCore/ignition/script-python/custom/ops/receiving/{code.py,resource.json}` exist | yes |
| S5 | `grep -rln "^def receiveOrder" services/ignition/projects` | exactly 1 file |
| S6 | JSON parse of every changed or added `view.json` and `resource.json` | OK |
| S7 | Jython 2.7 compile of `code.py` and of the changed view scripts | OK |
| S8 | `git diff --stat main -- services/ignition/projects/kanoaAPP services/ignition/projects/KANOA_SCRIPTS/ignition/script-python/kanoaScripts/custom/{asset,erp,erpExamples,import,items,lots,quality,stubs}` | empty |
| S9 | `git diff main -M --stat` shows `code.py` as a rename | logic diff is only the logger-name line |
| S10 | `kanoaMES/.../views/training` exists | no |

## Gateway checks

| # | Check | Expected |
|---|---|---|
| G1 | Gateway log after restart or scan | no script errors for `kanoaCustomCore` or `kanoaCustom` |
| G2 | In the Designer for `kanoaCustom`, the Project Library shows `custom/ops/receiving` (inherited) | present |
| G3 | Open a Perspective session on `kanoaMES` | Home shows the vendor welcome widget with no Receiving link, and no errors |

## Perspective scenarios (`kanoaCustom` session)

Compare each result with `evidence/before.md`.

| # | Steps | Expected |
|---|---|---|
| P1 | Home → Receiving link | Receiving Orders Schedule opens |
| P2 | Schedule: choose a date range that includes the test orders | same orders, due dates, statuses and received quantities as before |
| P3 | Select an order → Receive | Receive Material opens with order details and previously received lots |
| P4 | Receive a quantity from a truck into a tank | lot created and moved; the received quantity increases; log entries appear under `custom.ops.receiving` |
| P5 | Pending Transfers | same list as before; retrying a transfer works |
| P6 | Confirm receipt on an order with lots and a tank selected | lots transferred, order Closed, navigates Home |
| P7 | Try to receive on the closed order | same "no longer eligible" message as before |
| P8 | Open `training/receivingOrdersSchedule_ai_old` and `views/receivingOrdersSchedule` in the Designer preview | they load without script errors |

Record the results in `evidence/after.md`.
