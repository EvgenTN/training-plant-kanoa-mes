# Prerequisites check (T002), 2026-12-11

The source is read-only SQL against the local `kanoa` database (`mes.vwLotOperation`, `mes.vwLotOperationAssetLink`, `mes.vwSerialNumbers`) in the running Compose stack.

| Item | Result | Status |
|------|--------|--------|
| Lot operation **Receive** | `lotOperationId = 3`, `enabled = 1`, `allowOutputLots = 1`, `allowInputLots = 0` | ✅ |
| Asset links for Receive | **none** | ⚠️ See note |
| Serial **RCV** | `serialId = 1`, prefix `RCV`, `serialValue = 8`, `zfill = 5`, no suffix, `enabled = 1`. Next preview: `RCV00009`. | ✅ |

**Note on asset links**: The "At" selector (`kanoaAPP` `kanoa/core/templates/selectors/assetSelector`) applies `parentPathList` only when it is not empty. With no links, it lists every enabled asset the user may access. So + is still reachable, and the quickstart prerequisite "at least one asset link" is a recommendation, not a blocker. Linking Receive to the receiving area would narrow the "At" choices to valid receiving locations. That is a master-data decision outside this feature.

Because `allowInputLots = 0`, the Input Lots section stays hidden on Receive Material, which matches the spec assumption.
