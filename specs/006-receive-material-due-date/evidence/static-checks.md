# Static checks (2026-12-11)

| # | Check | Result |
|---|-------|--------|
| S1 | `python3 -m json.tool` on `training/receiveMaterial/view.json` | PASS |
| S2 | Compiled with the Gateway's own Jython (`jython-ia-2.7.4.0.jar`, run with `-S`): `receiving/code.py` and the new transform wrapped in `def transform(self, value, quality, timestamp):` | PASS, both compile |
| S3 | `git status` / `git diff` | PASS. New changes in `KANOA_SCRIPTS/.../receiving/code.py` (unstaged) and `receiveMaterial/view.json` (the `MM` state keeps the user's earlier staged edits) and `specs/006-*`. `git diff -- services/ignition/projects/kanoaAPP` is 0 lines. The other `M` entries were there before this feature. |
| S4 | `grep -c '"Schedule Date"' view.json` | PASS (0) |
| — | Structural JSON diff against the baseline copy | PASS. Exactly 2 changes: `root/children[5]/children[0]/props/text` (`lblScheduleLabel`) and `root/children[5]/children[1]/propConfig/props.text/binding/transforms[0]/code` (`lblScheduleValue`) |
| — | Serializer round trip on the unmodified view before editing | PASS (byte-identical) |
