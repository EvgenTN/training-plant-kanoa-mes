#!/bin/sh
# Generate the Mosquitto password file from environment values, then start the broker.
# No credentials are stored in version control.
set -eu

if [ -z "${MQTT_USERNAME:-}" ] || [ -z "${MQTT_PASSWORD:-}" ]; then
	echo "MQTT_USERNAME and MQTT_PASSWORD must be set" >&2
	exit 1
fi

mosquitto_passwd -b -c /mosquitto/config/passwd "$MQTT_USERNAME" "$MQTT_PASSWORD"
chown root:mosquitto /mosquitto/config/passwd
chmod 640 /mosquitto/config/passwd

exec /usr/sbin/mosquitto -c /mosquitto/config/mosquitto.conf
