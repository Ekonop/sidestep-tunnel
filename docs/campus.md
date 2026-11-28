# Campus / restrictive network notes

This project was built after testing the campus network at KIIT. The observed
filter is stricter than a simple SNI blacklist:

- Direct TLS to `store.steampowered.com` and `epicgames.com` resets after the
  ClientHello.
- Reusing the same IP with `-servername example.com` completes a TLS handshake,
  proving the block is SNI-driven.
- TCP/443, 80, 22, 1194, 8080, 8443 and 51820 are all reachable to a
  `portquiz.net`-style endpoint, so it is not a port block.
- QUIC/UDP 443 is blocked.
- Full-stream reassembly defeats local split/fake/OOB TCP and TLS-record
  fragmentation (`nfqws`, `tpws`, `--tlsrec`, disorder, fake packets).
- Domain fronting by `Host` does not work; the CDN routes by SNI.
- Cloudflare WARP (MASQUE and WireGuard) could not establish a tunnel.

## What can work

A real exit node outside the network:

1. **This project** on a VPS, reachable over TCP 443. REALITY presents the SNI of
   a normal site. If the campus allows that destination IP on 443, the tunnel
   carries Steam/Epic traffic.
2. **Phone hotspot / another network** for the affected machine.
3. **A commercial stealth VPN** with obfuscated TCP/443 transport. Tor is not
   suitable for Steam/Epic and is slow for video.
4. **A friend's machine / free cloud VM** running this same server container.

## What cannot work

- Fragmenting packets when the middlebox reassembles the whole TLS stream.
- Changing only the `Host` header while the SNI is blocked.
- DNS tricks; the reset happens after DNS resolution.
- WARP, if its endpoints are unreachable from that network.

## Test before deploying

From the client network:

```bash
nc -vz <vps-ip> 443
openssl s_client -connect <vps-ip>:443 -servername www.microsoft.com </dev/null | head
```

If TCP 443 to the VPS is blocked, no client-side configuration in this
repository will help. Use another exit.

## A note on expectations

A tunnel is not magic. It moves the traffic to a network that is not filtered.
The university can still block the VPS address, throttle it, or change policy.
Use the service in line with the network's acceptable-use rules.
