# Server deployment

## 1. Prepare the VPS

- Ubuntu 22.04/24.04 or Debian 12.
- Docker Engine + Compose plugin.
- A public IPv4 address.
- Inbound TCP 443 allowed by the cloud security group and the host firewall.

```bash
sudo apt update
sudo apt install -y docker.io docker-compose-v2 git
sudo systemctl enable --now docker
sudo usermod -aG docker "$USER"
```

Log out and back in so the group change applies.

## 2. Configure

```bash
git clone https://github.com/Ekonop/sidestep-tunnel.git
cd sidestep-tunnel
./scripts/gen-secrets.sh
```

Edit `.env`:

```ini
SERVER_ADDR=<public IPv4>
SERVER_PORT=443
SERVER_NAME=www.microsoft.com
DEST=www.microsoft.com:443
```

`SERVER_NAME` and `DEST` must refer to the same TLS 1.3 site. Prefer a site that
is reachable from the VPS and is not itself blocked on the client network.

## 3. Start only the server

```bash
docker compose up -d --build server
docker compose logs -f server
```

The log should contain `Xray ... started`. Verify the listener from your laptop:

```bash
nc -vz <public IPv4> 443
openssl s_client -connect <public IPv4>:443 -servername www.microsoft.com </dev/null
```

The certificate should be the real `www.microsoft.com` certificate, not a
self-signed proxy certificate.

## 4. Create a client profile

```bash
./scripts/gen-client.sh
```

This writes `dist/client-tun.json`, `dist/client-socks.json` and
`dist/vless-uri.txt` on the machine that holds `.env`. Copy only the profile you
need to the client; do not copy `.env` or the private key.

## 5. Firewall

Only TCP 443 is required for the tunnel. Keep SSH restricted to your own
addresses. Do not expose port 8443 directly; it is an internal container port.

```bash
sudo ufw allow 443/tcp
sudo ufw allow from <your-ip> to any port 22 proto tcp
sudo ufw enable
```

## 6. Updates and key rotation

```bash
git pull
docker compose up -d --build server
```

Rotating keys invalidates every client profile:

```bash
./scripts/gen-secrets.sh --force
./scripts/gen-client.sh
docker compose up -d --build server
```

Pinned versions are in `server/Dockerfile` and `client/Dockerfile`. Review
upstream release notes before changing them.

## Troubleshooting

| Symptom | Check |
| --- | --- |
| client connects, no traffic | `docker compose logs server`; confirm the client profile has the current UUID/public key/short id |
| server logs REALITY handshake errors | `SERVER_NAME` must match `DEST`'s certificate and the client's `server_name` |
| connection refused/timeout | security group, `ufw`, and whether the provider blocks 443 |
| works on cellular, not campus | the campus blocks the VPS address; see `docs/campus.md` |
| slow downloads | try a closer region; REALITY/`xtls-rprx-vision` performs best on clean TCP |
