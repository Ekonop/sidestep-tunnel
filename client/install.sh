#!/usr/bin/env bash
# Install sing-box and a TUN client config on Linux. Run as root.
set -euo pipefail

cd "$(dirname "$0")/.."

version="${SING_BOX_VERSION:-1.14.6}"
config="${1:-dist/client-tun.json}"

if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
  echo "run as root: sudo $0 [config.json]" >&2
  exit 1
fi

if [[ "$(uname -s)" != "Linux" ]]; then
  echo "this installer targets Linux; see docs/clients.md for macOS" >&2
  exit 1
fi

if [[ ! -f "$config" ]]; then
  echo "$config not found; run scripts/gen-client.sh first" >&2
  exit 1
fi

case "$(uname -m)" in
  x86_64|amd64) arch=amd64 ;;
  aarch64|arm64) arch=arm64 ;;
  *) echo "unsupported architecture: $(uname -m)" >&2; exit 1 ;;
esac

tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
curl -fsSL --retry 3 \
  "https://github.com/SagerNet/sing-box/releases/download/v${version}/sing-box-${version}-linux-${arch}.tar.gz" \
  -o "$tmp/sing-box.tar.gz"
tar -xzf "$tmp/sing-box.tar.gz" -C "$tmp" --strip-components=1
install -m 0755 "$tmp/sing-box" /usr/local/bin/sing-box

install -d -m 0700 /etc/sing-box
install -m 0600 "$config" /etc/sing-box/config.json
/usr/local/bin/sing-box check -c /etc/sing-box/config.json

cat > /etc/systemd/system/sing-box.service <<'EOF'
[Unit]
Description=sing-box (Sidestep tunnel client)
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
ExecStart=/usr/local/bin/sing-box run -c /etc/sing-box/config.json
Restart=on-failure
RestartSec=3
LimitNOFILE=1048576

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now sing-box.service

echo "installed; check status with: systemctl status sing-box"
echo "verify the exit IP with: curl -s https://ifconfig.me"
echo "uninstall with: systemctl disable --now sing-box && rm -f /etc/systemd/system/sing-box.service /usr/local/bin/sing-box && rm -rf /etc/sing-box"
