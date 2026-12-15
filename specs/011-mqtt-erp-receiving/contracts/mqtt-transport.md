# Contract: MQTT transport and configuration

## Topics

| Purpose | Config key | Default topic |
|---|---|---|
| Inbound receiving orders | orders | `training-plant/erp/receiving/orders` |
| Outbound confirmations | confirmations | `training-plant/erp/receiving/confirmations` |
| Dead letter | dlq | `training-plant/erp/receiving/dlq` |

Topics are configurable per environment; the defaults above are used for local development.

## Connection settings

| Setting | Local development | Non-local environments |
|---|---|---|
| Broker | Local broker service in Compose | Environment-supplied broker |
| Port | 1883 (internal network) | Environment-specific |
| QoS | 1 | 1 |
| Auth | On | On |
| TLS | Off | On |
| Credentials | Environment variables only; never committed or logged | Same |

## Configuration sources

- Compose environment variables (broker host/port, credentials, TLS, topics, QoS).
- Cirrus Link MQTT Engine connection and custom namespace exported under `services/ignition/config/resources/core/com.cirruslink.mqtt.engine.gateway/` (see `research.md`); the `ignition/tag-provider/MQTT Engine` resource is only a stub and is not the config location.
- Only the MQTT Engine capability of the Cirrus module is used; no Distributor/Transmission/Recorder features.

## Idempotency contract

Because QoS 1 permits duplicate delivery:
- Inbound handlers upsert by `RcvngOrderNum` and never create duplicate orders.
- Outbound `COMP` is guarded by a persisted per-order marker and published at most once.
- `STRT` is out of scope for Stage 1.
