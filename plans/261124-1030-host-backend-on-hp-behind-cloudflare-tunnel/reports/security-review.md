# Security review and threat model: host the backend on HP behind a Cloudflare Tunnel

Date: 2026-11-24 (Asia/Saigon). Executed for Phase 3 (`vchun-hp` host hardening).
References: `plan.md`, `reports/runtime-spike.md`, `reports/red-team-review.md` (F6, F7, F14), workspace `docs/rules/security.md`, ADR 0027, `RUN-HP/status/owner-o8a-o9.txt`, `RUN-HP/status/owner-o8b-o8c-o9-o11-done.txt`.

## 1. Host controls and owner steps

| Step | Scope | Status | Evidence observed on HP |
|---|---|---|---|
| `O-8a` | Read-only firewall & `sshd` state | **Done** (`11:55`) | `ufw` active (`DROP` incoming, `DROP` routed); `FORWARD` had `-j ts-forward` **before** `-j DOCKER-USER`; `sshd -T` had `PasswordAuthentication yes`; `53317/tcp+udp` open for LocalSend |
| `O-8b` | Block container egress (`172.30.224.0/19`) to LAN, `10.0.0.0/8`, tailnet (`100.64.0.0/10`), and link-local | **Done** (`12:00`) | `/etc/ufw/user.rules` contains all 4 `DENY FWD` rules in `ufw-user-forward`; **plus** `ariadnev-container-tailnet-drop.service` (`active`, `enabled`) inserts `iptables -I FORWARD 1 -s 172.30.224.0/19 -d 100.64.0.0/10 -j DROP` ahead of `ts-forward` so Tailscale cannot forward container traffic to the tailnet |
| `O-8c` | Close LocalSend port `53317` (`Q12 = close`) | **Done** (`12:00`) | Zero `53317` rules remain in `/etc/ufw/user.rules` or `/etc/ufw/user6.rules`; PM verified nothing listening on `53317` |
| `O-9` | Harden `sshd` (`PasswordAuthentication no`, `KbdInteractiveAuthentication no`, `PermitRootLogin no`) | **Done** (`12:00`) | PM verified password SSH login refused (`Permission denied (publickey)`) and key-based login OK |
| `O-11` | Install Arch advisory checker (`arch-audit`) | **Done** (`12:00`) | `arch-audit 0.2.0` installed on HP |
| `O-10` | Router port forwarding & UPnP off | **Deferred** | Owner is remote off the home LAN; execute when owner is on the home LAN (`http://192.168.1.1`) |
| `O-16` | Confirm 2FA on GitHub and Cloudflare | **Pending owner/PM confirmation** | Tracked for completion before production exposure (Phase 13) |

## 2. Container egress proof (before vs after `O-8b`)

Tested from `mcr.microsoft.com/dotnet/sdk:10.0.404` on scratch network `hardening-check` (`bridge`, `172.30.236.0/24`), removed cleanly afterwards (`docker network ls --filter name=hardening-check -q | wc -l` = `0`):

| Probe | Before (`runtime-spike.md` Step 10, `172.30.235.0/24`) | After `O-8b` (`hardening-check`, `172.30.236.0/24`) | Result |
|---|---|---|---|
| `curl -m 3 http://100.107.130.68:22` (`hoangs-macbook-pro`) | Connected (SSH banner received) | `curl: (28) Connection timed out after 3002 milliseconds` (`rc=28`) | **Blocked** |
| `curl -m 3 http://100.69.28.98:22` (`vchun-asus`) | Connected (SSH banner received) | `curl: (28) Connection timed out after 3001 milliseconds` (`rc=28`) | **Blocked** |
| `curl -m 3 http://192.168.1.1/` (LAN gateway) | Timed out (`rc=28`; host itself also timed out — no HTTP listener) | `curl: (28) Connection timed out after 3002 milliseconds` (`rc=28`) | **Blocked** (`/etc/ufw/user.rules` has `-A ufw-user-forward -d 192.168.0.0/16 -s 172.30.224.0/19 -j DROP`) |
| `getent hosts github.com && curl -sSI https://github.com` | `140.82.121.3`, `HTTP/2 200` | `20.247.166.64`, `HTTP/2 200` | **Allowed** |

## 3. Tailnet reachability (`tailscale status`)

Devices on the owner's tailnet (`<owner-tailnet-account>`, `tagged-devices`), read from `tailscale status` on 2026-11-24 (roles and statuses only; unrelated personal device hostnames redacted):

- `vchun-hp` (linux) — this host
- `hoangs-macbook-pro` (macOS) — active developer workstation (Vchun-PM / Vchun-Lead)
- `vchun-asus` (linux) — active personal node, offers exit node
- `1` Android TV node (`idle`, offers exit node), `2` personal mobile devices (`offline`), and `2` additional offline Linux nodes on the same tailnet account (`tagged-devices` / owner tailnet).

SSH over Tailscale is governed by the tailnet ACL and `sshd` (now key-only via `/etc/ssh/sshd_config.d/10-ariadnev-hardening.conf`), **not** by `ufw` (`ts-input` runs at the top of `INPUT`). No SSH port is open on the LAN or WAN (`ufw` default `DROP`, no rule for port `22`).

## 4. Update cadence (Q4)

Arch / Omarchy has no `unattended-upgrades`, and unattended `pacman -Syu` is unsafe. Cadence:
1. Weekly owner-run `ssh -t vchun-hp 'sudo pacman -Syu'` (never during a deploy), plus the weekly `ariadnev-host-audit` user timer (`checkupdates` + `arch-audit`, added in Phase 11) which fails loudly on advisories.
2. Container image tags and digests (`Dockerfile`, `deploy/hp/compose.yaml`) are updated manually per DEP-05.
3. LUKS requires console passphrase entry on kernel-update reboots (accepted residual risk `Q8`).

## 5. Threat model

### Assets
- **Production PostgreSQL (`platform`, `feed`, `identity`, `ingestion`)**: GitHub-linked account rows, refresh tokens, Data Protection key ring (certificate-encrypted from Phase 5), feed data.
- **Signing & encryption material**: OpenIddict signing and encryption PKCS#12 certificates, Data Protection certificate, `ARIADNEV_PROD_WEB_CLIENT_SECRET`, GitHub OAuth secret, Cloudflare Tunnel token.
- **The owner's whole synced `ak` vault (428 items)**: stored in a passwordless gnome-keyring behind LUKS (`Q2 = synced keychain`, `Q11` accepted for the private milestone), readable by any process running as `vchun-hp`.
- **Owner's LAN & tailnet peers**: `192.168.1.0/24` and tailnet machines listed above.

### Entry points
- Public HTTPS (`feed-api.ariadnev.com`) via Cloudflare edge -> outbound `cloudflared` tunnel -> `api:8080` only.
- GitHub OAuth callback (`/v1/connect/github/callback`).
- Outbound feed fetching from `ingestion` (`egress` network, protected by `AddressGuard` SSRF checks plus `O-8b`).
- SSH over Tailscale (`ts-input`, key-only auth).
- Local user account `vchun-hp` (runs stack containers, backups, and AI agent sessions; member of `docker`).
- Cloudflare and GitHub accounts (owner-controlled).
- Software supply chain (NuGet lock files, digest-pinned base/service images, signed releases).

### Attacker reach

| Starting point | What the attacker can reach |
|---|---|
| Internet | Public API routes (`/v1`, `/v1/feed/*`, `/v1/me`, `/v1/connect/*`, `/v1/health`, `/v1/alive`) through Cloudflare only. Management port (`8081`), readiness (`/v1/health/ready`), OpenAPI, Scalar, DB, RabbitMQ, Valkey, and Grafana (`127.0.0.1:13000`) are never exposed publicly. |
| Compromised `api` | `data` network services (`postgres` with non-superuser `ariadnev_app`, `rabbitmq`, `valkey`, `otel-lgtm`, `ingestion` gRPC), `edge` network (`cloudflared`), and outbound HTTPS (needed for GitHub OAuth). Blocked from LAN (`192.168.0.0/16`), `10.0.0.0/8`, tailnet (`100.64.0.0/10`), and link-local (`169.254.0.0/16`) by `O-8b` + `ariadnev-container-tailnet-drop.service`. Host `INPUT` permits only DNS (`172.17.0.1:53/udp`) from containers. |
| Compromised `ingestion` | `data` network services and outbound feed fetches on `egress`. Blocked from LAN, tailnet, and link-local at the kernel firewall layer (`O-8b`) in addition to application `AddressGuard`. |
| Compromised `cloudflared` | `edge` network (`api:8080`) and outbound Cloudflare edge. Blocked from LAN, tailnet, and link-local by `O-8b`. |
| Compromised Cloudflare account | Can route only addresses reachable from `cloudflared` (`api:8080` and public Internet). `O-8b` blocks routing LAN or tailnet devices through the tunnel. |
| Stolen tunnel token | Can register a rogue connector for `feed-api.ariadnev.com`; mitigated by rotating the token in Cloudflare dashboard and redeploying (`O-4a`/`O-4b`). |
| LAN device | Nothing listening on LAN (`ufw` `DROP` incoming, LocalSend `53317` closed by `O-8c`). |
| Local process as `vchun-hp` | **Everything on HP**: Docker socket (`docker` group is root-equivalent), container filesystems/`/proc`, backups, and all 428 items in the synced passwordless keyring (`Q3`, `Q11`). |

### Mitigations and residual risks
- **Relaxed container `read_only` (Phase 1 spike F2):** Docker Compose 5.6.1 refuses `environment:`-sourced Compose secrets when `read_only: true` is set (`file is the sole supported option`). Secret-taking containers (`api`, `ingestion`, `migrate`, `postgres`, `rabbitmq`, `valkey`, `cloudflared`) run with `read_only: false` while retaining `cap_drop: [ALL]`, `security_opt: [no-new-privileges:true]`, `tmpfs: [/tmp]`, and non-root container UIDs.
- **Secret injection via ephemeral bundle (`Q6`):** Because `ak secrets run --env` enforces a 16-pair limit, rejects non-AK directories, and blocks `agy`, attended deploys use `ak secrets bundle keygen` + `ak secrets bundle create` + `ak secrets run --bundle` and immediately `shred -u` the temporary key and bundle after `docker compose up -d`. Boot never calls `ak` and reuses existing containers.
- **`docker` group & whole synced vault (`Q2`, `Q3`, `Q11`):** Accepted for the private milestone (`Q2` keeps production refs in the synced keychain; `Q3`/`Q11` leave hosting under `vchun-hp`). Before public launch, move hosting to a dedicated service user running rootless Docker with an unsynced vault.
- **Other accepted residual risks:** 15-minute self-contained JWT access token validity after revocation (ADR 0027); manual Cloudflare setup vs OpenTofu (ADR 0016 / Stage 9 gate); single-disk backups until off-site R2 copy (`Q9`); Wi-Fi / notebook battery / manual LUKS console unlock (`Q8`); rate limits re-measured once Workers BFF goes live.
