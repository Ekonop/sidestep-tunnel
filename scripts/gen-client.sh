#!/usr/bin/env bash
# Render sing-box client configs and a vless:// share URI from .env.
set -euo pipefail

cd "$(dirname "$0")/.."

if [[ ! -f .env ]]; then
  echo ".env not found; run scripts/gen-secrets.sh first" >&2
  exit 1
fi

set -a
# shellcheck disable=SC1091
. ./.env
set +a

: "${UUID:?UUID missing from .env}"
: "${PUBLIC_KEY:?PUBLIC_KEY missing from .env}"
: "${SHORT_ID:?SHORT_ID missing from .env}"
: "${SERVER_NAME:?SERVER_NAME missing from .env}"
: "${SERVER_ADDR:?SERVER_ADDR missing from .env}"
: "${SERVER_PORT:?SERVER_PORT missing from .env}"

FLOW="${FLOW-xtls-rprx-vision}"
mkdir -p dist

export UUID PUBLIC_KEY SHORT_ID SERVER_NAME SERVER_ADDR SERVER_PORT FLOW
envsubst '${UUID} ${PUBLIC_KEY} ${SHORT_ID} ${SERVER_NAME} ${SERVER_ADDR} ${SERVER_PORT} ${FLOW}' \
  < client/config.tun.template.json > dist/client-tun.json
envsubst '${UUID} ${PUBLIC_KEY} ${SHORT_ID} ${SERVER_NAME} ${SERVER_ADDR} ${SERVER_PORT} ${FLOW}' \
  < client/config.socks.template.json > dist/client-socks.json

{
  printf 'vless://%s@%s:%s?encryption=none' "$UUID" "$SERVER_ADDR" "$SERVER_PORT"
  printf '&security=reality&sni=%s&fp=chrome&pbk=%s&sid=%s&type=tcp' "$SERVER_NAME" "$PUBLIC_KEY" "$SHORT_ID"
  if [[ -n "$FLOW" ]]; then
    printf '&flow=%s' "$FLOW"
  fi
  printf '#Sidestep-Tunnel\n'
} > dist/vless-uri.txt

chmod 600 dist/client-tun.json dist/client-socks.json dist/vless-uri.txt

echo "Wrote:"
echo "  dist/client-tun.json    (system-wide TUN; run as root)"
echo "  dist/client-socks.json  (SOCKS on 127.0.0.1:1080)"
echo "  dist/vless-uri.txt"
