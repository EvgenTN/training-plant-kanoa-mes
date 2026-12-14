# Static checks: 010 (2026-12-14)

| # | Check | Result |
|---|---|---|
| S1 | `json.load` of RM, LOE and OLE `view.json` | OK ✅ |
| S2 | Jython 2.7.4 (Gateway `jython-ia-2.7.4.0.jar`, `-S`) `compile()` of the LOE "+" script, the OLE `custom.lotEventInfo` transform and the OLE `custom.defaultItemPath` transform, each wrapped in its function signature | 3 OK, 0 failures ✅ |
| S3 | `git diff --stat main -- services/ignition/projects/kanoaAPP` | empty ✅ |
| S4 | `git diff -U0` of the three views | Only C1–C4: LOE params `itemId`/`itemUnitId` and their propConfig, the "+" script params line, the RM bindings and static params, the OLE new-event block, and the OLE selector preset. The pencil script, `sendOutputLotEvent` and `outputLotItemSelected` are unchanged ✅ |

All three files were written with `scratchpad/tools/ignjson.py`. A round trip before editing was byte-identical (see `baseline.txt`).

## T007: selector key

- `mes.vwItem` exposes `path` but no `itemPath` column.
- `system.kanoa.item.getItems` returns `itemPath`: vendor views read it in 9 places, and the OLE handler stores it.
- The vendor tree selector matches its preset on the `path` column (`treePath` default).
- Equality of the two is not guaranteed, so the selector preset uses `path` from its own lookup (see the T010 deviation below). `lotEventInfo.itemPath` keeps `itemPath`.

## T010: loop check (deviation from C4)

- **Deviation**: C4 planned `values.path` ← `lotEventInfo.itemPath`. Instead it is bound to a new read-only OLE property, `custom.defaultItemPath`. That property's binding on `view.params.value` returns the item's `path` only for a new event that has an `itemId`, and `None` otherwise.
- **Why there is no loop**: `custom.defaultItemPath` depends only on the popup params. A manual pick or Clear changes `lotEventInfo` but never the preset, so the selector's `custom.params` onChange is never re-triggered by the editor.
  - **Manual pick**: the selector's own `sendUpdate` → `outputLotItemSelected` → handler (unchanged).
  - **Clear**: the selector's clear → handler sets item empty. The preset stays, but `setPath` is already True, so nothing is re-applied.
- **Data not yet loaded**: if the selector's data arrives after the preset, the vendor onChange returns while `data` is empty. It applies the preset once the data arrives (path unchanged, `setPath` False from onStartup), then sets `setPath` = True.
- **Also confirmed**: `lotEventInfo`, the data that is saved, gains no extra keys.
