#!/usr/bin/env bash
# Publish a RECEIVESCHED receiving order to the local MQTT broker.
#
# Usage: ./tools/create-receiving-order.sh <order-number>
# Example: ./tools/create-receiving-order.sh TST_RCV_000003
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

sed -E "s/TST_RCV_[A-Za-z0-9_]+/${ORDER_NUM}/g" "$TEMPLATE" | podman exec -i training-plant-kanoa-mes_mosquitto_1 sh -c 'mosquitto_pub -h 127.0.0.1 -u "$MQTT_USERNAME" -P "$MQTT_PASSWORD" -t training-plant/erp/receiving/orders -s -q 1'

echo "Published receiving order: $ORDER_NUM"
