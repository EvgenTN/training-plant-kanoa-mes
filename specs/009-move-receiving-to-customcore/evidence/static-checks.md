# Static checks: 009 (2026-12-14)

The checks run on the staged tree of branch `009-move-receiving-to-customcore`. `git grep` covers tracked files only. The gitignored Gateway cache `services/ignition/projects/.resources/` still holds old copies; the Gateway regenerates it.

| # | Command / method | Result |
|---|---|---|
| S1 | `git grep -n 'kanoaScripts.custom.ops.receiving' -- services \| wc -l` | 0 ✅ |
| S2 | `git grep -n 'kanoaScripts.receiving' -- services \| wc -l` | 0 ✅ (includes the view-script logger, see note) |
| S3 | `KANOA_SCRIPTS/.../kanoaScripts/custom/ops/receiving` exists? | absent ✅ |
| S4 | `ls kanoaCustomCore/ignition/script-python/custom/ops/receiving` | `code.py resource.json` ✅ |
| S5 | `git grep -l '^def receiveOrder' -- services` | 1 file: `kanoaCustomCore/.../custom/ops/receiving/code.py` ✅ |
| S6 | `json.load` of every added/modified/renamed `.json` under `services/ignition/projects` | 8 files OK ✅ |
| S7 | Jython 2.7.4 (`jython-ia-2.7.4.0.jar` from the Gateway container, `-S`) `compile()` of `code.py` and of the 12 view scripts that reference `custom.ops.receiving` (each wrapped in a function) | 13 OK, 0 failures ✅ |
| S8 | `git diff --cached --stat main -- kanoaAPP KANOA_SCRIPTS/.../custom/{asset,erp,erpExamples,import,items,lots,quality,stubs}` | empty ✅ |
| S9 | `git diff --cached -M --stat main` on the module | `code.py` renamed, 2 insertions and 1 deletion: the logger name plus one `Updated` docstring line ✅. `resource.json` renamed, unchanged ✅ |
| S10 | `git ls-files kanoaMES/.../views/training` | 0 files ✅ |

Additional checks:
- 22 caller lines changed in 5 views. The word diff shows only `kanoaScripts.custom.ops.receiving` → `custom.ops.receiving`. Each new reference follows `=`, `=` or a tab, never a `.`, so none can resolve to a `self.custom` attribute.
- The 2 `kanoaScripts.custom.ops.erp` calls in `kanoaCustomCore` are unchanged.
- `git diff --cached -M main --stat`: 29 files, 35 insertions, 9,824 deletions (the deleted `kanoaMES` training views).
