# Gateway checks: 010 (2026-12-14)

**Restart**: `podman exec training-kanoa-mes-yp_kanoa_1 /usr/local/bin/ignition/gwcmd.sh -r`, approved by the user, at about 14:44 UTC.

| Check | Result |
|---|---|
| `curl http://localhost:8088/StatusPing` | `{"state":"RUNNING"}` ✅ |
| Gateway scripts restarted for all 8 projects (kanoaCustomCore and kanoaCustom included) | ✅ |
| Errors or warnings mentioning outputLotEventEditor, lotOperationEditor, receiveMaterial, `defaultItemPath`, `lotEventInfo` or `custom.ops` | none ✅ |
| Gateway cache `.resources/` holds the new OLE (contains `defaultItemPath`) | 1 entry ✅ |

## Log entries that already appeared before this change

These are not caused by this feature:
- `convertDictListToDataset ... Kanoa Ops License Expired` and the `updateAssetOEETimer` failure: logged 14 times before the restart, since 2026-12-09. Receiving worked in features 008 and 009 with them present.
- `MigrationLog` table migration errors (142 before the restart), the HASP license driver message, and the `kanoaMES` managed tag provider update: these are Gateway startup noise.
