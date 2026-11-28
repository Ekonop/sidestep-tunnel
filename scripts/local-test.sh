#!/usr/bin/env bash
# Build the stack and prove that traffic reaches a service through the REALITY tunnel.
set -euo pipefail

cd "$(dirname "$0")/.."

if [[ ! -f .env ]]; then
  ./scripts/gen-secrets.sh
fi

# The local client talks to the compose service name, and the compose server
# listens on 8443 internally. The host publish port defaults to 9443 because
# 8443 is commonly taken by a local reverse proxy.
export SERVER_ADDR="${LOCAL_SERVER_ADDR:-server}"
export SERVER_PORT="${LOCAL_SERVER_PORT:-9443}"
export CONFIG_TEMPLATE="${LOCAL_CONFIG_TEMPLATE:-/usr/local/share/xray/config.test.template.json}"

cleanup() {
  if [[ "${KEEP:-0}" == "1" ]]; then
    echo "KEEP=1: leaving containers running"
    return
  fi
  docker compose down -v >/dev/null 2>&1 || true
}
trap cleanup EXIT

# Build directly instead of through BuildKit: some networks block the build
# frontend/registry metadata lookups even though the daemon can pull images.
# `--network host` lets the build use the host resolver. `--pull=false` is used
# only when the base image is already present, so a fresh machine can still pull.
BUILD_ARGS=(--network host)
if docker image inspect alpine:3.22 >/dev/null 2>&1; then
  BUILD_ARGS+=(--pull=false)
fi
DOCKER_BUILDKIT=0 docker build "${BUILD_ARGS[@]}" -t sidestep-tunnel-server ./server
DOCKER_BUILDKIT=0 docker build "${BUILD_ARGS[@]}" -t sidestep-tunnel-client ./client

docker compose up -d --no-build

for i in $(seq 1 60); do
  if curl -fsS --max-time 4 --socks5-hostname 127.0.0.1:1080 \
      http://target/ 2>/dev/null | grep -q 'sidestep-tunnel-ok'; then
    echo "PASS: request traversed the REALITY tunnel"
    exit 0
  fi
  sleep 2
done

echo "FAIL: tunnel did not carry the test request" >&2
docker compose ps >&2 || true
docker compose logs --tail=120 server client target >&2 || true
exit 1
