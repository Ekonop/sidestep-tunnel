#!/bin/sh
set -eu

: "${UUID:?UUID is required (run scripts/gen-secrets.sh)}"
: "${PRIVATE_KEY:?PRIVATE_KEY is required (run scripts/gen-secrets.sh)}"
: "${SHORT_ID:?SHORT_ID is required (run scripts/gen-secrets.sh)}"

SERVER_NAME="${SERVER_NAME:-www.microsoft.com}"
DEST="${DEST:-${SERVER_NAME}:443}"
PORT="${PORT:-8443}"
FLOW="${FLOW-xtls-rprx-vision}"

case "$UUID" in
  *changeme*|*xxxxxxxx*|"") echo "refusing placeholder UUID" >&2; exit 1 ;;
esac

mkdir -p /home/xray
CONFIG_TEMPLATE="${CONFIG_TEMPLATE:-/usr/local/share/xray/config.template.json}"
envsubst '${UUID} ${PRIVATE_KEY} ${SHORT_ID} ${SERVER_NAME} ${DEST} ${PORT} ${FLOW}' \
  < "$CONFIG_TEMPLATE" > /home/xray/config.json

# Fail before opening the port if the rendered config is invalid.
xray run -test -c /home/xray/config.json >/dev/null

exec xray run -c /home/xray/config.json
