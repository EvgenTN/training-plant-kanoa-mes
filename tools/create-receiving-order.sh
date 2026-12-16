#!/usr/bin/env bash
# Publish a RECEIVESCHED receiving order to the local MQTT broker.
#
# Usage: ./tools/create-receiving-order.sh <order-number>
# Example: ./tools/create-receiving-order.sh TST_RCV_000003
#
# The mosquitto broker container name is derived from COMPOSE_PROJECT_NAME
# (from the environment, otherwise .env in the repo root, defaulting to
# training-plant-kanoa-mes) using Compose's generated naming scheme:
# <COMPOSE_PROJECT_NAME>_mosquitto_1.
set -euo pipefail

if [ "$#" -ne 1 ]; then
	echo "Usage: $0 <order-number>" >&2
	exit 1
fi

ORDER_NUM="$1"

case "$ORDER_NUM" in
	''|*[!A-Za-z0-9_-]*)
		echo "Error: order number must be non-empty and contain only letters, digits, '_' or '-'." >&2
		exit 1
		;;
esac

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEMPLATE="$REPO_ROOT/specs/011-mqtt-erp-receiving/contracts/receivesched-template.xml"

if [ ! -f "$TEMPLATE" ]; then
	echo "Error: template not found: $TEMPLATE" >&2
	exit 1
fi

# Read KEY=value from $REPO_ROOT/.env without sourcing it (sourcing would
# execute expansions in values such as passwords). Prints nothing when the
# key is absent; the last occurrence wins, matching Compose.
read_env_value() {
	local key="$1" value=""
	if [ -f "$REPO_ROOT/.env" ]; then
		value="$(grep -E "^[[:space:]]*(export[[:space:]]+)?${key}=" "$REPO_ROOT/.env" | tail -n 1 || true)"
		value="${value#*=}"
		value="${value%$'\r'}"
		case "$value" in
			\"*\") value="${value:1:-1}" ;;
			\'*\') value="${value:1:-1}" ;;
		esac
	fi
	printf '%s' "$value"
}

COMPOSE_PROJECT_NAME="${COMPOSE_PROJECT_NAME:-$(read_env_value COMPOSE_PROJECT_NAME)}"
MOSQUITTO_CONTAINER="${COMPOSE_PROJECT_NAME:-training-plant-kanoa-mes}_mosquitto_1"

case "$MOSQUITTO_CONTAINER" in
	''|[-_.]*|*[!A-Za-z0-9_.-]*)
		echo "Error: invalid mosquitto container name '$MOSQUITTO_CONTAINER'." >&2
		echo "Set a valid COMPOSE_PROJECT_NAME in $REPO_ROOT/.env." >&2
		exit 1
		;;
esac

if ! podman container exists "$MOSQUITTO_CONTAINER" 2>/dev/null; then
	echo "Error: mosquitto container '$MOSQUITTO_CONTAINER' not found." >&2
	echo "Start the stack first ('podman-compose up -d mosquitto'), or check COMPOSE_PROJECT_NAME in $REPO_ROOT/.env." >&2
	exit 1
fi

sed -E "s/TST_RCV_[A-Za-z0-9_]+/${ORDER_NUM}/g" "$TEMPLATE" | podman exec -i "$MOSQUITTO_CONTAINER" sh -c 'mosquitto_pub -h 127.0.0.1 -u "$MQTT_USERNAME" -P "$MQTT_PASSWORD" -t training-plant/erp/receiving/orders -s -q 1'

echo "Published receiving order: $ORDER_NUM"
