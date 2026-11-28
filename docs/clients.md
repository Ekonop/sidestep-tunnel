# Client setup

## Linux: TUN, system-wide

```bash
./scripts/gen-client.sh
sudo ./client/install.sh dist/client-tun.json
systemctl status sing-box
curl -s https://ifconfig.me
```

The last command should print the VPS address. To stop the tunnel:

```bash
sudo systemctl stop sing-box
```

To remove it:

```bash
sudo systemctl disable --now sing-box
sudo rm -f /etc/systemd/system/sing-box.service /usr/local/bin/sing-box
sudo rm -rf /etc/sing-box
```

The installer uses the glibc build of sing-box because desktop Linux normally
has glibc. On Alpine use the `-musl` release and the same config.

## Linux: SOCKS only (no root)

Useful for testing or for applications that support a SOCKS proxy:

```bash
sing-box run -c dist/client-socks.json
curl --socks5-hostname 127.0.0.1:1080 https://ifconfig.me
```

## macOS 12+

Install sing-box, then run the TUN profile as root:

```bash
brew install sing-box
sudo mkdir -p /usr/local/etc/sing-box
sudo install -m 0600 dist/client-tun.json /usr/local/etc/sing-box/config.json
sudo sing-box check -c /usr/local/etc/sing-box/config.json
sudo sing-box run -c /usr/local/etc/sing-box/config.json
```

For a persistent service, create
`/Library/LaunchDaemons/io.sidestep.tunnel.plist`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>io.sidestep.tunnel</string>
  <key>ProgramArguments</key>
  <array>
    <string>/opt/homebrew/bin/sing-box</string>
    <string>run</string>
    <string>-c</string>
    <string>/usr/local/etc/sing-box/config.json</string>
  </array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
  <key>StandardErrorPath</key><string>/var/log/sidestep-tunnel.log</string>
</dict>
</plist>
```

On Intel Macs the Homebrew path is `/usr/local/bin/sing-box`; adjust the
`ProgramArguments` entry. Then:

```bash
sudo chown root:wheel /Library/LaunchDaemons/io.sidestep.tunnel.plist
sudo launchctl bootstrap system /Library/LaunchDaemons/io.sidestep.tunnel.plist
```

macOS may ask for permission to add a VPN/network extension; sing-box TUN uses a
utun interface and requires root. Stop with:

```bash
sudo launchctl bootout system /Library/LaunchDaemons/io.sidestep.tunnel.plist
```

## Android / iOS (roadmap)

sing-box has mobile clients that can import the generated `vless://` URI. This
repository does not ship a mobile app. The URI contains the UUID, public key and
short id; treat it like a password.

## Verifying

```bash
curl -s https://ifconfig.me          # exit IP
curl -s https://www.cloudflare.com/cdn-cgi/trace | grep -E 'ip=|loc='
```

If the exit IP is unchanged, the TUN route is not active or another VPN is
taking precedence. Check `ip route` / `scutil --dns` and stop other VPN clients.

## Common problems

- **`operation not permitted` opening TUN**: run as root (or grant the binary
  the required capability; root is simpler and supported by the installer).
- **DNS fails but IPs work**: keep the `dns` section in the TUN profile; it sends
  DNS over the tunnel to `1.1.1.1`.
- **No traffic after suspend**: restart sing-box; some network managers remove
  the default route that `auto_route` installed.
- **Games still direct**: a game with its own proxy/VPN setting may bypass the
  TUN route; disable in-game proxies.
- **`strict_route` breaks LAN access**: remove `strict_route` from the TUN
  inbound if you need local devices, accepting a higher leak risk.
