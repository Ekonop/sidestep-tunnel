# Architecture

## Roles

| Component | Implementation | Runs on |
| --- | --- | --- |
| Server | Xray-core, VLESS inbound with REALITY | VPS / container |
| Client | sing-box, TUN inbound, VLESS outbound | laptop/desktop |
| Test client | sing-box with SOCKS inbound | local Compose stack |
| Target | nginx static page | local Compose stack only |

## Data path

1. The client captures traffic in a TUN interface (`sidestep0`).
2. sing-box wraps TCP/UDP flows in VLESS and opens a TLS 1.3 connection to
   `SERVER_ADDR:SERVER_PORT`.
3. The TLS ClientHello uses `SERVER_NAME` (default `www.microsoft.com`) and a
   `uTLS` fingerprint (`chrome`).
4. Xray's REALITY listener checks the authentication data embedded in the
   handshake. A valid client is accepted; anything else is forwarded to `DEST`
   (a real TLS site), which makes the listener indistinguishable from that site.
5. Accepted VLESS streams are proxied by Xray's `freedom` outbound to the
   destination.

No TLS certificate is stored or renewed on the server. The camouflage
certificate comes from the destination site during the handshake.

## Why TUN on the client

A SOCKS proxy only helps applications that understand SOCKS. Steam, Epic,
Heroic, Lutris and game launchers generally do not. TUN mode routes the whole
machine, so launchers and downloads work without per-app proxy settings.

The local Compose client deliberately uses SOCKS instead: it is enough to prove
the tunnel carries traffic and it does not require `CAP_NET_ADMIN` in a test
container.

## Ports

- Public: `${SERVER_PORT}` (443 in production) -> server container port 8443.
- Internal server: Xray `0.0.0.0:8443` as an unprivileged user.
- Local client: SOCKS `127.0.0.1:1080`, exposed only on loopback.
- Local target: nginx on port 80 inside the Compose network.

Publishing 443 on the host is a Docker port mapping; the Xray process itself
does not need to bind a privileged port.

## Failure and cleanup

- Server container restart: Docker restarts it; Xray has no firewall state to
  clean up because it is a userspace proxy.
- Client crash: the TUN interface disappears with the process; `strict_route`
  prevents traffic from leaking outside the tunnel while it is up.
- REALITY destination unreachable: authenticated clients can still connect, but
  unauthenticated probes will fail the camouflage handshake. Pick a `DEST` that
  the VPS can reach reliably.
- Port 443 blocked: the tunnel cannot connect. There is no client-side trick in
  this project that makes an unreachable IP reachable.

## Security boundaries

- The server has no management API, database, or web panel.
- Secrets are environment variables; the container runs as a non-root user.
- The client config contains the UUID, public key, short id and server address.
  Treat it as a credential, not as public documentation.
- REALITY protects against passive identification and naive active probing; it
  is not a substitute for operational security or a patched host.
