# Quickstart: MQTT ERP Receiving Integration (Stage 1)

Validation guide for the end-to-end feature. Implementation details belong in `tasks.md`.

## Prerequisites

- Docker Compose stack from the repository root.
- Cirrus Link MQTT Engine module mounted and enabled in Compose (only this Cirrus capability).
- Local broker credentials supplied via environment (see `.env.example`); no secrets in files.
- An MQTT client for manual publish/subscribe (`mosquitto_pub`/`mosquitto_sub`, MQTTX, or equivalent).
- Access to the existing receiving screens for material receipt and order close.

## Setup

1. Copy `.env.example` to `.env` and fill broker credentials locally; keep `.env` untracked.
2. Start the stack: `docker compose up -d`.
3. Confirm the Gateway is running and MQTT Engine shows a connected client with the configured credentials and TLS off for local development.
4. Confirm the exported Cirrus connection/namespace configuration is present in version control (see `research.md` for the exact resource path).
5. Subscribe to the confirmation topic before testing:
   - `mosquitto_sub -h <broker> -u <user> -P <pass> -t training-plant/erp/receiving/confirmations -v`
6. Optionally subscribe to the dead-letter topic to observe rejected messages:
   - `mosquitto_sub -h <broker> -u <user> -P <pass> -t training-plant/erp/receiving/dlq -v`

## Validation scenarios

### 1. Inbound order ingest

- Publish one valid RECEIVESCHED XML message (sample based on the provided template; header `Status=CRT`, first item row populated) to `training-plant/erp/receiving/orders` at QoS 1.
- Expected: one MES receiving order named by `RcvngOrderNum` appears, with item/description, required quantity, unit, ISO due date, and `Scheduled` status from the message. No schedule block and no asset assigned.
- Verify the order metadata contains the inbound `RcvngOrderItemNum` and `DeliveryOrderItem`.
- Re-run: publish the identical message again. Expected: still exactly one order; a duplicate is recognized in logs; no new side effects.

### 2. Multi-row and invalid input

- Publish a message with two item rows. Expected: first row used; warning logged.
- Publish malformed XML and a message missing a required field. Expected: no order created; named-logger error with topic and identifier when parseable; one dead-letter message when configured.
- Publish a message with an item/unit that cannot be created. Expected: no order created; actionable error logged.

### 3. Completion confirmation

- Receive material against the order through the existing UI, creating one or more lots.
- Close/complete the order via the existing `confirmOrderReceipt` action.
- Expected on the confirmation topic: exactly one `COMP` RECEIVECONF message.
  - Header `MessageType=RECEIVECONF`, `Status=COMP`, `RcvngOrderNum` matches the order.
  - One `ReceivingOrderItems_Row` per received lot.
  - Each row: echoed line identifiers; material from Kanoa item; empty `ActualDeliveredSalesQuantity`; `SalesUOM` = Kanoa item unit name; `GoodsReceivedQty` = that lot's own received quantity (not a running total).
  - Preserved `_Columns` metadata blocks; row tag names as in `ReceivingOrderItems_Row`.
  - No `STRT` message anywhere.

### 4. Once-only and retry

- Trigger close/complete again and rerun the retry timer. Expected: no second `COMP` published.
- Restart the Gateway and rerun the retry timer. Expected: no duplicate `COMP` (persisted `mqttCompSent` marker).
- Simulate a broker outage at close time: stop the broker, close an order, confirm no marker is set and no message is delivered, restart the broker and allow the retry timer to run. Expected: exactly one `COMP` delivered afterwards and marker set.

### 5. Boundaries

- Confirm no new operator steps or screen changes.
- Confirm `KANOA_SCRIPTS` and `kanoaAPP` are unchanged (`git diff --stat`).
- Check logs for credential leakage; none permitted.

## Contract references

- Inbound XML: [contracts/receivesched-inbound.md](contracts/receivesched-inbound.md)
- Outbound XML: [contracts/receiveconf-outbound.md](contracts/receiveconf-outbound.md)
- Transport/topics: [contracts/mqtt-transport.md](contracts/mqtt-transport.md)
- State and validation rules: [data-model.md](data-model.md)
