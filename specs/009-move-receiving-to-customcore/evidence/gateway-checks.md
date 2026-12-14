# Gateway checks: 009 (2026-12-14)

**Restart**: `podman exec training-kanoa-mes-yp_kanoa_1 /usr/local/bin/ignition/gwcmd.sh -r`, approved by the user. The Gateway stopped at 10:45:12 and was RUNNING again shortly after.

| # | Check | Result |
|---|---|---|
| — | `curl http://localhost:8088/StatusPing` | `{"state":"RUNNING"}` ✅ |
| — | Gateway scripts restarted for all 8 projects, `kanoaCustomCore` and `kanoaCustom` included | ✅ |
| G1 | Errors after the restart mentioning `receiving`, `custom.ops`, `ImportError` or `AttributeError` | none ✅ |
| — | Gateway cache `.resources/` rebuilt | 3 entries contain `custom.ops.receiving`; 0 contain the old path or old logger name ✅ |
| — | `GET /data/perspective/client/kanoaCustom` | HTTP 200 ✅ |
| — | New `kanoaCustom` session created at 10:46:15 | ✅ |

## Log entries that already appeared before this change

These are not caused by the move:

- **`checkAssetSchedule` JythonExecException** ("Gateway Context not available"), at 10:45:33 during startup. This is Kanoa's own startup timer in `GatewayOpsScheduleModule`. It appears 44 times in logs from before the restart, for example 2026-12-08 12:13:17.
- **`OutOfMemoryError: Java heap space`** while serving `/data/perspective/project/kanoaCustom`, at 10:45:43, as a browser session reconnected. It appears 8 times before the restart (2026-12-10, 2026-12-11 ×3, and more). The Gateway heap is `wrapper.java.maxmemory=1024`. The next session request succeeded. Consider raising the heap in a separate change.

G2, G3 and P1–P8: see `after.md` (run by the user).
