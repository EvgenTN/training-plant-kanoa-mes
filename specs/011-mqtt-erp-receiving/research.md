# Research: MQTT ERP Receiving Integration (Stage 1)

All technical unknowns from `plan.md` are resolved below. Findings are grounded in the repository at the current commit; no files were modified by this research.

## 1. Cirrus MQTT Engine scripting publish API

- **Decision**: Publish with `system.cirruslink.engine.publish(mqttServerName, topic, payloadByteArray, qos, retained)`. Use server name `Chariot SCADA` (the exported server resource name), QoS `1`, `retained=False`, and encode the XML string to a UTF-8 `byte[]` before publishing.
- **Rationale**: The pinned module (`services/third-party-modules/MQTT-Engine-signed.modl`, Cirrus Link MQTT Engine `5.0.5.2026100716`) contains `com/cirruslink/mqtt/engine/common/EngineAbstractScriptModule.properties` with `publish.desc=Publishes a message` and parameters `mqttServerName`, `topic`, `payload` (byte array), `qos`, `retained`. `EngineFunctions.class` exposes `publish(String, String, byte[], int, boolean) -> void`. No repository code calls this yet.
- **Alternatives considered**: (a) Paho jar — rejected by the user and absent from the repo; (b) MQTT Transmission `system.cirruslink.transmission.publish` — Transmission is not installed/required; (c) raw socket MQTT implementation — unjustified complexity.
- **Scope note**: This is MQTT Engine's own transport capability, not the vendor's broker/recorder/distributor. The spec's "MQTT client capability only" assumption holds when read as "MQTT Engine transport only; no vendor broker, tag-publishing, recording, or distribution features."

## 2. Cirrus Gateway config layout and gaps

- **Decision**: Cirrus connection, server-set, and namespace config lives under `services/ignition/config/resources/core/com.cirruslink.mqtt.engine.gateway/` — **not** under `ignition/tag-provider/` (that provider config is only a stub with `nonUseCount`). Add the ERP custom namespace and its server-set mapping there; export/commit the result.
- **Evidence**:
  - `general/config.json`: `enableEngine=true`, `useCirrusEncoder=true`.
  - `server/Chariot SCADA/config.json`: `url=tcp://localhost:1883`, `username=admin`, encrypted password object, `cleanSession=true`, `keepAlive=30`, `serverSet=Default Set`.
  - `server-set/Default Set/config.json`: `primaryHostEnabled=true`.
  - `default-namespace/Sparkplug B/config.json`: `spBv1.0/#`; `default-namespace/Elecsys/config.json`: disabled.
  - `namespace-server-set/` maps each namespace to `Default Set`.
  - `ignition/tag-provider/MQTT Engine/config.json`: only `type=MANAGED` and `nonUseCount`; no connection/topic/QoS settings.
- **Gaps to close during implementation**:
  - No `custom-namespace` resource exists; add one for `training-plant/erp/receiving/orders` with `qoS1=true`, `jsonPayload=false` (raw XML string tag), a `rootFolder`/`tagName`, and `charset=UTF-8`; map it to `Default Set`.
  - No exported QoS value exists; `qoS1=true` on the custom namespace plus QoS `1` on publish covers the contract.
  - No subscription for the ERP topics exists.
  - `tcp://localhost:1883` must point to the Compose broker service name once the broker is added.
  - No broker service and no `MQTT_*` variables exist in `docker-compose.yaml`, `.env.example`, or `.env`.
- **Alternatives considered**: Configuring the connection manually only in the Gateway UI and not exporting it — rejected by feature decision Q8=A (reproducible from version control).

## 3. Inbound XML delivery path (no generic Cirrus callback exists)

- **Decision**: Configure a Cirrus custom namespace that maps the orders topic into a raw string tag in the MQTT Engine tag provider (`jsonPayload=false`), and wire a **Gateway tag-change script in `kanoaCustomCore`** that calls the inbound handler in `custom.erp.mqtt`. The tag-change script is a thin hook; all parsing, validation, idempotency, and Kanoa writes live in the module.
- **Rationale**: The module advertises custom-namespace keys `subscription`, `qoS1`, `rootFolder`, `tagName`, `jsonPayload`, `charset`, `writableTags`, but no generic inbound message-callback scripting API. A raw-payload tag plus tag-change hook is the only Cirrus-native route for XML payloads without adding another MQTT client library. `xml.dom.minidom` is the repository-demonstrated Jython-compatible parser (one inline use in `kanoaAPP`, which remains untouched).
- **Alternatives considered**: (a) Cirrus JSON-to-tag mapping — cannot carry the SAP Rowsets XML structure; (b) Paho or another client library with a message callback — rejected (user chose Cirrus, no jar in repo); (c) HTTP/WebDev endpoint — not MQTT and would change ERP integration; (d) gateway timer polling of a tag — redundant with tag-change and less timely.
- **Implementation note**: Confirm the exact tag path produced by the namespace in the Gateway UI before writing the tag-change hook; derive it from `rootFolder`/`tagName`. Tag-change scripts are an Ignition `data.bin` gateway resource, so export/commit the resource after configuring it in Designer/Gateway.

## 4. Completion hook and per-lot quantities

- **Decision**: Hook at `data['closed'] = True` in `confirmOrderReceipt(workOrderId, tankAssetId, authUser)`, `services/ignition/projects/kanoaCustomCore/ignition/script-python/custom/ops/receiving/code.py:1138`, immediately before the success log and `makeResult('SUCCESS', ...)`. The actual function name is **`confirmOrderReceipt`**; `confirmReceiptAndCloseOrder` does not exist anywhere in the repo.
- **Rationale**: This is the only path that verifies the order is really `Closed` (`:1132-1137`) and is already called by the operator view (`.../views/training/receiveMaterial/view.json:1033`). Hooking there satisfies "successful close only" without changing operator behavior.
- **Per-lot data**: The close function already enumerates distinct Receive output events per lot at `:1069-1078` (`lotId`, `lotName`) and reads per-lot quantities with `system.kanoa.lot.getLotActivity({'lotId': lotId, 'hasQty': True})` at `:1087-1093`. Reuse this pattern in the confirmation builder; do **not** use `getReceivedQtyForOrder()` (`:429-480`), which returns a cumulative total and violates the non-cumulative per-lot rule.
- **Result contract**: unchanged `makeResult` shape (`status`, `message`, `data`); the publish hook must not alter the operator-visible outcome (log publish failure, leave marker unset, let the retry timer handle it).
- **Alternatives considered**: Hook in the Perspective view — rejected (Gateway work, no operator screen changes); hook on status update alone — rejected (no access to per-lot data and risk of publishing for non-ERP orders).

## 5. Retry timer hook

- **Decision**: Add a Gateway timer script in `kanoaCustomCore` that calls a single module function to scan closed ERP orders lacking the `mqttCompSent` marker and retry the publish.
- **Rationale**: No timer, startup, shutdown, or tag-change script exists in any exported event-script resource today (`KANOA_SCRIPTS` and `kanoaMES` `data.bin` contain only unrelated handlers; `kanoaCustomCore` has no event-script directory). The timer is required by decision Q7=B and must live in client-specific scope.
- **Alternatives considered**: Retry only on next operator close — rejected by the user (would miss the event); external scheduler — not version-controlled Gateway state.

## 6. Once-only marker atomicity

- **Decision**: Set `mqttCompSent` only after a successful publish; before publishing, check the marker and skip if present. To avoid a double publish when the marker write fails after a successful publish, record a `mqttCompPending` marker (with message id) **before** publish, treat pending + a matching published message as sent on retry, and never publish twice for the same order/message id.
- **Rationale**: The spec edge case "publish succeeded but marker could not be recorded" explicitly requires no second `COMP`. A two-phase pending/sent marker in Kanoa order metadata is the only idempotent approach available with `system.kanoa.*` and no new tables.
- **Alternatives considered**: Publish then mark — fails the stated edge case; mark then publish — loses confirmations if publish fails. Both rejected.

## 7. XML parsing/building

- **Decision**: Use `xml.dom.minidom` (`parseString`, `getElementsByTagName`, `toxml`) for both inbound parsing and outbound assembly. Preserve `_Columns`/`Table` metadata blocks verbatim by embedding the template blocks as constants rather than regenerating them from column metadata.
- **Rationale**: Only XML parser demonstrated in repo code; Jython 2.7-compatible. No reusable XML helper exists, so keep helpers inside `custom.erp.mqtt`.
- **Alternatives considered**: `xml.etree.ElementTree` — not demonstrated in this runtime; Java `DocumentBuilder` — more verbose and unnecessary.

## 8. Script module layout

- **Decision**: Create `services/ignition/projects/kanoaCustomCore/ignition/script-python/custom/erp/mqtt/` with `code.py` and a leaf `resource.json` using `scope: "A"`, `version: 1`, `restricted: false`, `overridable: true`, `files: ["code.py"]`, `attributes.hintScope: 2` — identical to the existing `custom/ops/receiving/` module. Package folders above the leaf remain plain directories with no `resource.json` (feature 009 convention).
- **Rationale**: Matches the exported Ignition 8.3 layout and keeps all new code in the approved client project. `KANOA_SCRIPTS` and `kanoaAPP` are untouched.

## 9. Verification method

- **Decision**: Use actual **Jython 2.7.4** compilation for all new/changed `.py` files (the convention from features 008/009), not `python3 -m py_compile`. Add repo-diff guards (`git diff --stat`) to prove `KANOA_SCRIPTS`/`kanoaAPP` are unchanged, plus end-to-end MQTT publish/subscribe checks and rerun-for-idempotency as described in `quickstart.md`.
- **Rationale**: Python 3 syntax checks can accept code Jython 2.7 rejects (the repo contains Jython-2 constructs such as `except java.lang.Exception, e`); prior features established Jython 2.7.4 compile as the standard gate.

## 10. Broker credentials in exported config

- **Decision**: Mosquitto credentials come from `.env` (`MQTT_USERNAME`, `MQTT_PASSWORD`) with placeholders in `.env.example`; no plaintext secrets are committed. The Cirrus connection resource may retain Ignition's encrypted password object from the Gateway export, but if env-only credentials are required, a thin Gateway startup hook applies them at startup via `system.cirruslink.engine.updateConfig(...)` (advertised by the pinned module). Document whichever path is used in `README.md`.
- **Rationale**: Reconciles Q8=A (export/committed Cirrus config) with Q8=3 (credentials from environment, no committed secrets).
- **Alternatives considered**: Committing a plaintext password in Compose or Mosquitto config — prohibited; leaving the current hard-coded `localhost:1883`/`admin` connection — unusable with a Compose broker.
