# Implementation Plan: MQTT ERP Receiving Integration (Stage 1)

**Branch**: `011-mqtt-erp-receiving` | **Date**: 2026-12-15 | **Spec**: [spec.md](spec.md)

**Input**: Feature specification from `/specs/011-mqtt-erp-receiving/spec.md`

## Summary

ERP receiving orders arrive as RECEIVESCHED Rowsets XML on a configured MQTT topic and are turned into Kanoa receiving orders, idempotently keyed by `RcvngOrderNum`. When an operator completes/closes such an order in the existing receiving workflow, MES publishes exactly one `COMP` RECEIVECONF message back to ERP, with one row per received lot carrying that lot's own non-cumulative quantity. Transport is provided by the already-activated Cirrus Link MQTT Engine; all MES reads/writes go through `system.kanoa.*`. Stage 1 sends no `STRT` messages.

## Technical Context

**Language/Version**: Jython 2.7.4 inside Ignition 8.3.10 (Gateway scope); compile checks use Jython 2.7.4, not Python 3.

**Primary Dependencies**: Ignition 8.3.10; KanoaMES 1.15.11; Cirrus Link MQTT Engine `5.0.5.2026100716` (pinned at `services/third-party-modules/MQTT-Engine-signed.modl`, already activated locally); `system.cirruslink.engine.publish(mqttServerName, topic, payloadByteArray, qos, retained)` with server `Chariot SCADA`; local Mosquitto broker for development. Cirrus config is exported under `services/ignition/config/resources/core/com.cirruslink.mqtt.engine.gateway/`.

**Storage**: KanoaMES SQL Server database via `system.kanoa.*` only; no new tables and no direct SQL. Inbound line identifiers and the `COMP` pending/sent markers are stored as Kanoa production order metadata.

**Testing**: No automated unit-test harness exists. Verification is Jython 2.7.4 compilation, repo-diff guards, and end-to-end manual checks against the running stack using an MQTT client (`mosquitto_pub`/`mosquitto_sub` or MQTTX) and the existing receiving screens. Rerun required to prove idempotency.

**Target Platform**: Linux Docker Compose local development stack; Ignition Gateway scope only (no Designer/Perspective changes).

**Project Type**: Ignition Gateway integration: exported script modules plus exported Gateway/config and Compose resources.

**Performance Goals**: A valid inbound order becomes visible within one minute (SC-001). No stricter latency target.

**Constraints**: QoS 1; auth on; TLS off for local broker and on for non-local brokers; `KANOA_SCRIPTS` and `kanoaAPP` untouched; no secrets committed; all MES writes via `system.kanoa.*`; new custom modules require recorded Principle VI approval; operator screens unchanged.

**Scale/Scope**: One receiving plant; one order per inbound message (first item row only); one `COMP` per order; low message volume; Stage 1 excludes `STRT`, vendor/vehicle/location fields, and multi-row inbound processing.

**Resolved in Phase 0** (see [research.md](research.md)): Cirrus publish signature and config tree; raw-payload custom namespace plus Gateway tag-change hook for inbound XML; `confirmOrderReceipt` close hook at `custom/ops/receiving/code.py:1138` with per-lot Receive events for quantities; a Gateway timer for pending `COMP` retries; `xml.dom.minidom` for XML; leaf `resource.json` module layout; Jython 2.7.4 verification; pending/sent metadata markers for once-only publish. No `NEEDS CLARIFICATION` items remain.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principle | Gate | Assessment (post-design re-check) |
|-----------|------|-----------------------------------|
| I. Version-Controlled Gateway State | Must pass | PASS: pinned Cirrus module already mounted; Cirrus connection/namespace config has a concrete exported tree (`core/com.cirruslink.mqtt.engine.gateway/`); new tag-change/timer hooks and Compose/env changes are exportable/version-controlled; verification evidence in `quickstart.md`. |
| II. Respect Ignition Project Boundaries | Must pass | PASS: new module, tag-change hook, and timer hook all in `kanoaCustomCore`; `KANOA_SCRIPTS` and `kanoaAPP` untouched; no inherited resources duplicated. |
| III. Jython 2.7 and Ignition API Compatibility | Must pass | PASS: Jython 2.7.4 compile gate; `xml.dom.minidom`, `system.kanoa.*`, and Cirrus scripting APIs are runtime-compatible; tabs, lowerCamelCase, Args/Returns/Updated docstrings. |
| IV. API-First, Idempotent Data Operations | Must pass | PASS: all MES reads/writes via `system.kanoa.*`; lookup by `RcvngOrderNum`; pending/sent metadata markers; no direct SQL; validate before writes; explicit errors. |
| V. Verifiable, Observable Changes (non-negotiable) | Must pass | PASS: named logger, start/outcome logs with order/lot ids, no secrets; Jython compile, diff guards, end-to-end and rerun checks in `quickstart.md`. |
| VI. Kanoa-First, No Custom Components or Methods (non-negotiable) | Must pass | PASS: explicit pre-implementation approval recorded below; no new UI components; custom code limited to one new module, one hook in the approved receiving module, and thin Gateway hooks. |

Post-design re-check after Phase 1: all six principles PASS. Gate violations: none.

### Principle VI Approval Record (required before code is written)

**Request**: Approve new custom Gateway script methods and a minimal extension to one approved custom module.

**Requirement**: Bridge ERP Rowsets XML over MQTT to Kanoa orders and back, with once-only completion confirmations.

**Native assets evaluated and why insufficient**:
- `system.kanoa.order.*`, `system.kanoa.item.*`, `system.kanoa.lot.*` — sufficient for all MES reads/writes and metadata, but do not parse ERP XML, map ERP business keys, publish MQTT messages, deduplicate deliveries, or retry failed publishes. Used for every MES operation.
- Cirrus Link MQTT Engine — sufficient for MQTT transport (subscribe/publish, QoS 1, connection management, namespaces) but operates on tags/JSON/Sparkplug payloads and has no knowledge of ERP Rowsets XML, Kanoa order identity, per-lot confirmation content, or the once-only `COMP` business rule. Used for transport only.
- Ignition Gateway tag-change / startup / timer script hooks — sufficient as thin configuration hooks to invoke handlers, but must not hold reusable business logic. Used as hooks only.
- Existing `custom.ops.receiving` (already approved custom module) — owns the receiving workflow; a single call at successful close in `confirmOrderReceipt` is needed to trigger the confirmation. Extending an approved module beyond its documented purpose requires this renewed approval.

**Proposed names and locations**:
- New module `custom.erp.mqtt` in `services/ignition/projects/kanoaCustomCore/ignition/script-python/custom/erp/mqtt/` — configuration resolution, XML parse/build, inbound handler, publish, dedup and retry helpers.
- Minimal extension of `custom.ops.receiving` in `services/ignition/projects/kanoaCustomCore/ignition/script-python/custom/ops/receiving/code.py` — one call to the confirmation publisher at `data['closed'] = True` in `confirmOrderReceipt`; no receiving business logic moved and no change to the operator-visible result.
- Thin Gateway hooks in `kanoaCustomCore` (tag-change for the raw-payload orders tag, timer for pending `COMP` retries, optional startup for env-driven broker credentials) — configuration only; exported after setup. **Implementation deviation (2026-12-15)**: gateway-level tag scripts cannot access project `custom.*` modules (verified at runtime: `ImportError: No module named custom`), so tag-timer/tag-change resources were abandoned and the hooks were implemented as Ignition 8.3 Gateway Event Scripts stored as plain `.py` resources with `resource.json` attributes in `kanoaCustomCore` (`ignition/tag-change/ERP Receiving Orders/onTagChange.py`, `ignition/timer/ERP MQTT Confirmations Retry/handleTimerEvent.py`; layouts generated from Ignition's own `ScriptConfig` resource mappings — no serialized `data.bin`). No startup script is used: the 60s retry timer applies env broker configuration via `custom.erp.mqtt.applyBrokerConfiguration()` (`system.cirruslink.engine.updateConfig`, fixed client ID + persistent session for QoS 1). Runtime testing also showed Cirrus `publish` returns success while its client is disconnected and the message is lost, so COMP sending additionally probes broker reachability and verifies delivery via a loopback custom namespace (`ERP Receiving Confirmations`) before `mqttCompSent` is set; unconfirmed publishes stay pending and republish with the same `MessageID` after a grace period.

**Ongoing maintenance cost**: The ERP↔Kanoa field mapping and Rowsets XML templates must be updated when the ERP contract changes; the confirmation assembly must follow Kanoa lot/order APIs across upgrades. Scope is limited to one new module, one small close hook, thin Gateway hooks, and exported configuration. No UI fork is created.

**Approval**: Requested and granted in the feature session (2026-12-15) as part of the agreed Stage 1 approach; recorded here before implementation per Principle VI.

## Project Structure

### Documentation (this feature)

```text
specs/011-mqtt-erp-receiving/
├── plan.md              # This file (/speckit-plan output)
├── research.md          # Phase 0 output
├── data-model.md        # Phase 1 output
├── quickstart.md        # Phase 1 output
├── contracts/           # Phase 1 output (MQTT XML contracts)
└── tasks.md             # Phase 2 output (/speckit-tasks, NOT created here)
```

### Source Code (repository root)

```text
docker-compose.yaml
.env.example
README.md
services/third-party-modules/MQTT-Engine-signed.modl   # pinned module (existing)
services/ignition/config/resources/core/com.cirruslink.mqtt.engine.gateway/  # server, namespace, mapping (exported)
services/ignition/projects/kanoaCustomCore/ignition/script-python/custom/erp/mqtt/
services/ignition/projects/kanoaCustomCore/ignition/script-python/custom/ops/receiving/
services/ignition/projects/kanoaCustomCore/ignition/{tag-change,timer}/          # Gateway Event Script .py resources (thin hooks)
```

**Structure Decision**: Gateway-scoped, client-specific implementation in `kanoaCustomCore` only; MQTT transport via exported Cirrus Engine configuration plus a raw-payload custom namespace; no Perspective, Vision or WebDev resources; shared and vendor projects untouched. Hook and config resource paths are grounded in repository evidence (see `research.md`).

## Complexity Tracking

| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|-------------------------------------|
| New custom methods (`custom.erp.mqtt`) and extension of `custom.ops.receiving` (Principle VI) | ERP-specific XML↔Kanoa orchestration, idempotency, once-only confirmation, and retry are not provided by KanoaMES or Cirrus Engine | Using Cirrus custom namespaces/tag mapping alone cannot express ERP Rowsets XML, business-key upserts, per-lot confirmation payloads, or a persistent once-only guard; doing the mapping in the ERP hook module would violate the agreed project boundary |
