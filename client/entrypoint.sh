#!/bin/sh
set -eu

: "${SERVER_ADDR:?SERVER_ADDR is required}"
: "${SERVER_PORT:?SERVER_PORT is required}"
: "${UUID:?UUID is required}"
: "${PUBLIC_KEY:?PUBLIC_KEY is required}"
: "${SERVER_NAME:?SERVER_NAME is required}"
: "${SHORT_ID:?SHORT_ID is required}"

FLOW="${FLOW-xtls-rprx-vision}"

mkdir -p /home/singbox
envsubst '${SERVER_ADDR} ${SERVER_PORT} ${UUID} ${FLOW} ${SERVER_NAME} ${PUBLIC_KEY} ${SHORT_ID}' \
  < /usr/local/share/sing-box/config.template.json > /home/singbox/config.json

sing-box check -c /home/singbox/config.json
exec sing-box run -c /home/singbox/config.json
