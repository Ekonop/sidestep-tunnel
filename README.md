# Sidestep Tunnel

A small, self-hosted **VLESS + REALITY** tunnel for networks that filter TLS by
SNI. The server is an Xray-core container; the client is a sing-box TUN profile.

This is the transport layer only. It is separate from the [Sidestep DPI
bypass GUI](https://github.com/Cosmic-Infinity/Sidestep): Sidestep rewrites
packets locally, while this project gives you a real exit node elsewhere.

```
 app / Steam / browser
        │
        ▼
  sing-box TUN  ── VLESS + REALITY / TCP 443 ──►  Xray VPS  ──►  internet
```

## What it does

- Speaks ordinary TLS 1.3 to the outside. Unauthenticated probes are forwarded
  to a real site (`www.microsoft.com` by default), so the listener looks like
  that site rather than a proxy.
- Carries TCP and UDP (including QUIC where the client network permits it) over
  one authenticated VLESS connection.
- Keeps the server stateless: no database, no web panel, no TLS certificate to
  renew. REALITY derives its camouflage from the destination site's certificate.
- Runs the server as an unprivileged container user on port 8443; publish it as
  443 on the VPS.

## Requirements

- A VPS with a public IPv4 address and Docker + Compose.
- TCP 443 reachable from the client network. UDP is optional.
- A client machine where you can run sing-box as root (TUN mode).

## Quick start (local test)

This starts three containers: the REALITY server, a sing-box client with a SOCKS
listener, and an HTTP target that is only reachable through the tunnel.

```bash
./scripts/gen-secrets.sh
./scripts/local-test.sh
```

`local-test.sh` prints `PASS: request traversed the REALITY tunnel` after a
request to `http://target/` has gone through the REALITY server. It tears the
containers down afterwards; use `KEEP=1 ./scripts/local-test.sh` to inspect them.
The host publish port defaults to `9443`; override with `LOCAL_SERVER_PORT` if
needed.

Manual equivalent:

```bash
SERVER_PORT=9443 \
CONFIG_TEMPLATE=/usr/local/share/xray/config.test.template.json \
docker compose up -d --build
curl --socks5-hostname 127.0.0.1:1080 http://target/
docker compose down -v
```

If your Docker build cannot reach the registry (for example a DNS-restricted
network), run the same commands through the system Docker daemon:
`sudo -H docker compose up -d --build`. On a host where `docker` points at a
different context, `sudo -H` makes the system daemon use its own `/root`
configuration.

The test exercises the real Xray/sing-box protocol path. It does **not** prove
that a particular campus firewall will allow TCP 443 to your VPS.

## Deploy the server on a VPS

1. Point `SERVER_ADDR` in `.env` at the VPS public IP and set `SERVER_PORT=443`.
2. Open TCP 443 in the VPS firewall / cloud security group.
3. Start only the server:

```bash
docker compose up -d --build server
docker compose logs -f server
```

The server container listens on 8443 internally and is published as
`${SERVER_PORT}:8443`. The default REALITY destination is
`www.microsoft.com:443`; change `SERVER_NAME` and `DEST` together if you prefer
another TLS 1.3 site that the VPS can reach.

## Install the client

```bash
./scripts/gen-client.sh
sudo ./client/install.sh dist/client-tun.json
```

The installer downloads the pinned sing-box release, writes
`/etc/sing-box/config.json` with mode 0600, and enables a systemd service. Verify:

```bash
systemctl status sing-box
curl -s https://ifconfig.me        # should be the VPS address
```

For a one-off SOCKS test without TUN:

```bash
sing-box run -c dist/client-socks.json
curl --socks5-hostname 127.0.0.1:1080 https://ifconfig.me
```

macOS and manual client instructions are in [docs/clients.md](docs/clients.md).

## Configuration

`scripts/gen-secrets.sh` writes `.env`:

| Key | Meaning |
| --- | --- |
| `UUID` | VLESS user id |
| `PRIVATE_KEY` / `PUBLIC_KEY` | X25519 REALITY keypair |
| `SHORT_ID` | REALITY short id |
| `SERVER_NAME` | SNI presented by client and checked by REALITY |
| `DEST` | real TLS site the server forwards unauthenticated probes to |
| `SERVER_ADDR` | public server address used in client configs |
| `SERVER_PORT` | public TCP port (443 in production) |
| `SOCKS_PORT` | local SOCKS port for the test client |
| `FLOW` | `xtls-rprx-vision` (recommended) or empty |

Pinned versions live in the Dockerfiles: Xray `v26.11.9`, sing-box `1.14.6`.

## Why REALITY rather than a plain TLS proxy

A plain VPN exposes a TLS certificate and an SNI that a filter can block. A
REALITY listener accepts a client only when the client proves possession of the
X25519 public key; everyone else is proxied to the real destination site. That
removes the "obvious proxy" signal and avoids certificate renewal.

It does not defeat a firewall that blocks the VPS IP entirely, performs full
stream reassembly, or allowlists only specific destinations. In those networks
the only reliable options are a different exit (cellular hotspot, allowed
tunnel provider) or a different network.

## Security

- `.env` contains the server's private key. It is git-ignored and written with
  mode 0600. Never commit or paste it.
- Rotate `UUID`, `SHORT_ID` and the keypair if `.env` leaks; regenerate the
  client config afterwards.
- The server container runs as an unprivileged user and exposes only the Xray
  inbound. It has no shell service and no admin API.
- Pin image versions and review upstream releases before upgrading.
- This is a single-user/small-team setup. There is no rate limiting or user
  management.

## Repository layout

```
server/          Xray VLESS+REALITY container
client/          sing-box container for the local SOCKS test, TUN templates, installer
scripts/         secret generation, client rendering, local end-to-end test
docs/            architecture, VPS/Azure notes, client/platform notes
compose.yaml     server + client + target test stack
```

## Licensing

Project code is GPL-3.0-or-later. Xray-core is MPL-2.0 and sing-box is
GPL-3.0-or-later; the containers retain their upstream license notices under
`/usr/local/share/licenses` and link to their source repositories.
