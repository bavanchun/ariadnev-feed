---
title: "Host the backend on HP behind a Cloudflare Tunnel"
description: "Run backend releases on the owner's HP machine as standard containers under Docker Compose and systemd user units, reachable from the Internet only through a Cloudflare Tunnel, with production secrets from the ak vault, a production GitHub OAuth App, verified Postgres backups, host hardening, a tag-only release flow and a real reboot test."
status: complete
priority: P1
effort: 11d
branch: develop
tags: [backend, hosting, security, operations, docs]
blockedBy: []
blocks: []
created: 2026-11-24
---

# Host the backend on HP behind a Cloudflare Tunnel

## Overview

Owner decision (Vchun-PM session, 2026-11-24 10:22 +07): "Host công khai luôn". The HP machine replaces the Stage 9 VPS for the backend and is reachable from the Internet through a Cloudflare Tunnel. The owner asked for four outcomes:

1. **Reachability:** other machines reach the API over HTTPS on a public hostname.
2. **Real callback:** a GitHub OAuth callback that is not `localhost`.
3. **Production credentials:** a dedicated production OAuth App and production secrets.
4. **Reboot survival:** the stack starts again on its own after a reboot, proven by a real reboot test.

Source order: `AriadnevFeed-run/be/answers/pm-order-hp-public-host.md`. Baseline: the HP run smoke `AriadnevFeed-run/be/escalations/e-milestone-hp-run-smoke.md`. This plan covers every scope bullet of the order and each of the seven hosting gaps the smoke found (see the [coverage table](#coverage-of-the-order-and-the-smoke-gaps)). The red-team review (`reports/red-team-review.md`, F1–F26) has been applied; the plan writer report lists where each finding was fixed.

"Reachable" is not "launched". The Stage 9 legal review and production-like load scenarios still gate inviting the public.

## Facts found on HP that shape this plan (2026-11-24, read-only checks)

| Fact | Consequence |
|---|---|
| Omarchy (Arch-based) on a notebook (battery `BAT0`, Wi-Fi `wlo1` only, LAN `192.168.1.0/24`, router `192.168.1.1`). The root disk is LUKS-encrypted. SDDM autologin. Linger on. systemd 262. logind ignores the lid switch, no idle daemon runs, and Wi-Fi power save is off | A reboot waits for the LUKS passphrase at the console. Wi-Fi and the battery are availability risks (ADR). `preflight.sh` and the host audit timer check the lid, idle and power-save settings so the machine does not start sleeping. `unattended-upgrades` does not exist on Arch (Q4) |
| ufw is **enabled**, with default `DROP` on INPUT and no rule for port 22 (SSH is already closed on the LAN). It allows LocalSend `53317/tcp` and `53317/udp` from anywhere (IPv4 and IPv6). Container DNS goes to `172.17.0.1:53` (`/etc/docker/daemon.json` `"dns": ["172.17.0.1"]`, resolved stub on that address), which ufw allows only from `172.16.0.0/12` and `192.168.0.0/16`. ufw-docker's `DOCKER-USER` chain first jumps to `ufw-user-forward`, then returns (allows) any private source | Every stack network uses a fixed subnet inside `172.30.224.0/19` so DNS works (F1). Without an extra rule, containers can open connections to the home LAN and probably the tailnet (F6). The owner adds `ufw route deny` rules for the stack's source range (step O-8b). LocalSend is an owner choice (Q12) |
| Docker 29.9.2 rootful, enabled at boot. Compose 5.6.1. The user is in group `docker`. No default address pools are configured (Docker may pick `192.168.x` pools that overlap the LAN) | Fixed subnets stop that. Docker-published ports bypass ufw, so the stack publishes only a loopback port for Grafana. Membership of `docker` is root-equivalent and agents run as this user (Q3) |
| The ak vault backend is gnome-keyring with a passwordless keyring, so it is plaintext at rest behind LUKS and mode 0600. ak sync is on (428 items). `ak secrets run` starts only real binaries and checks exec grants keyed by secret, project slot, caller fingerprint and purpose. Allows expire after 24 h unless "Allow until revoked" is chosen. Worktrees are separate project slots. Exit 9 is an approval cool-down. `ak secrets approve` refuses to run under an agent | Boot never reads the vault. Deploys read it attended, with a fixed `--project` and `--purpose` (F3). An Internet-facing HP holds the owner's whole synced vault (F14, Q11) |
| `cloudflared` not installed | It runs as a pinned container. Nothing is installed system-wide |
| Cloudflare Universal SSL covers the apex and one subdomain level only | The plan uses **`feed-api.ariadnev.com`** (Q1) |
| Backend `v0.2.0` has no forwarded headers (OpenIddict refuses HTTP outside Development), binds Ingestion gRPC to loopback, and has no images or rate limits | The first deployable tag is **`v0.3.0`** (phase 12, Q5) |

## Target runtime

```text
Internet --HTTPS--> Cloudflare edge --(outbound tunnel)--> cloudflared (172.30.250.10) --HTTP--> api (172.30.250.20):8080

production project "ariadnev-feed" (fixed subnets; rehearsal project "ariadnev-feed-rehearsal" uses 172.30.240-243)
  edge    172.30.250.0/24  bridge               cloudflared, api
  data    172.30.251.0/24  internal, no egress  api, ingestion, postgres, rabbitmq, valkey, otel-lgtm
  egress  172.30.252.0/24  bridge               ingestion (feed fetching)
  ops     172.30.253.0/24  bridge               otel-lgtm (Grafana on 127.0.0.1:13000 only)
host firewall: containers from 172.30.224.0/19 cannot open connections to 192.168.0.0/16, 10.0.0.0/8, 100.64.0.0/10, 169.254.0.0/16
```

- Images `ariadnev-feed-api` and `ariadnev-feed-ingestion` are built on HP from a release tag with the backend `Dockerfile`, whose base images are pinned by digest.
- Runtime files live in backend `deploy/hp/`, so every tag carries its own compose file and scripts. There is one shared `compose.yaml` and one override per project (`deploy/hp/projects/{production,rehearsal}.yaml`: subnets, fixed addresses, trusted proxy, Grafana port). On HP: `~/srv/ariadnev-feed/{source,releases/<tag>,current,backups,state}`.
- Secrets: the vault is read only by attended `ak secrets run --project <fixed> --purpose <fixed> … -- /usr/bin/docker compose … up`. Compose `secrets:` with an `environment` source become files under `/run/secrets/`, read through a key-per-file configuration source. Boot and crash recovery reuse the existing containers. The spike proves this, including in the exact read-only, non-root container shape (F2).
- Supervision: `ariadnev-feed.service` (oneshot, starts and stops the existing containers, health gate) and `ariadnev-feed-tunnel.service` (cloudflared). The tunnel unit runs only while `state/public-enabled` exists. That marker is written only by `tunnel-on.sh` and removed only by `tunnel-off.sh`, and deploys and rollbacks respect it (F13). Timers handle backups, restore checks and the host audit.
- Releases: `deploy-release.sh vX.Y.Z` accepts only a tag reachable from `origin/main`. It backs up whenever the database volume exists, refuses to migrate without a verified dump from the same run, records whether migrations ran, and prints the right rollback path (F10).

## Safety rules for production on HP (F5)

- Only `deploy-release.sh`, `rollback.sh`, `tunnel-on.sh`, `tunnel-off.sh` and the systemd units use the project name `ariadnev-feed`. Every test, rehearsal and worker run uses another project name (`ariadnev-feed-rehearsal`, `ariadnev-feed-test`, `ariadnev-spike`).
- No script in `deploy/hp/` runs `docker compose down`, `docker volume rm`, `docker volume prune`, `docker system prune` or `docker image prune -a` against production. The shared helper `deploy/hp/lib.sh` refuses any teardown whose project is `ariadnev-feed`. Rehearsal teardown goes through `deploy/hp/rehearsal-teardown.sh`, which refuses the production name.
- From phase 13 on, no plan step stops or removes production containers or volumes, except the units' own `stop` and the documented rollback and restore commands.
- The lead adds one line to `PROTOCOL-HP.txt`: never run `docker compose down`, `docker volume rm/prune` or `docker system prune` on HP without the lead. A guard rule in the policy bundle is an owner question (Q15).
- No AppHost run and no image build while a release gate or a deploy runs (F23).

## Decisions taken in this plan (owner or lead may overrule)

| Decision | Reason |
|---|---|
| Hostname `feed-api.ariadnev.com`, issuer `https://feed-api.ariadnev.com/v1/` | Free Universal SSL coverage (Q1) |
| Runtime files in backend `deploy/hp/`. The infra repo is unchanged | A tag carries the compose file that matches its configuration keys |
| Images built on HP from the tag, no registry. CI builds the same Dockerfile (C1) | No registry token on HP |
| The same image versions as the green smoke (see [Pinned versions](#pinned-versions)) | Least surprise |
| Non-superuser application role in Postgres | Smaller blast radius |
| Certificates live in the vault as base64 PKCS#12. Each certificate kind accepts a current and a previous entry. Previous Data Protection certificates only decrypt. Validity 730 days, with an expiry alarm at 60 days and a tested rollover (F9, Q16) | ADR 0027 asks for rotation before production traffic |
| Rate-limit keys (F8, Q14). Browser navigations (`/v1/connect/authorize`, the GitHub callback) are limited by client IP. `/v1/connect/token`, `/revoke` and `/userinfo` are limited by client IP for unauthenticated attempts, and by the authenticated `client_id` with a high limit. REST routes are limited by token subject when a valid bearer token is present, by IP otherwise. IPv6 clients are keyed by `/64`. Re-measure when the BFF is live | The BFF makes every token call, so a per-IP limit would put every user in one bucket |
| Trusted proxy = cloudflared's fixed address `/32` only (F19) | Nothing else on the host can forge forwarded headers |
| No CORS. Redirect URIs stay `https://feed.ariadnev.com/auth/callback` and `/` | FE-02; unchanged contract |
| Rehearsal secrets (`ARIADNEV_REHEARSAL_*`, environment `development`) for phases 8–10. Production secrets are created only in phase 13, from the reviewed `v0.3.0` tag, after Q2, Q3 and Q11 are answered (F4) | Production values never come from an unreviewed worktree |

## Phases

| # | Phase | Repo | Depends on | Branch | PR title | Status |
|---|---|---|---|---|---|---|
| 1 | [Runtime spike on HP](./phase-01-runtime-spike-on-hp.md) | none (report) | none | none | none | Done |
| 2 | [Hosting decision records](./phase-02-hosting-decision-records.md) | workspace | 1; Q1, Q11 answered | `docs/host-backend-on-hp` | `docs(adr): host the backend on the owner's machine behind a Cloudflare Tunnel` | Done (ws#34) |
| 3 | [Host hardening and threat model](./phase-03-host-hardening-and-threat-model.md) | none (report), owner sudo | 1; Q12 answered | none | none | Done (O-10 deferred to home LAN; O-16 done) |
| 4 | [Proxy and hosting configuration](./phase-04-proxy-and-hosting-configuration.md) | backend | 1 | `feature/trusted-proxy-and-container-hosting` | `feat(hosting): trust the tunnel proxy and run the hosts in containers` | Done (be#36) |
| 5 | [Secrets and certificates](./phase-05-secrets-and-certificates.md) | backend | 4; Q16 answered | `feature/file-secrets-and-certificate-rollover` | `feat(identity): load secrets from files and roll certificates over` | Done (be#37) |
| 6 | [Rate limits and challenge headers](./phase-06-rate-limits-and-challenge-headers.md) | backend | 5; Q14 answered | `feature/api-rate-limits` | `feat(api): rate-limit public and sign-in routes` | Done (be#38) |
| 6a | Frontend `api:sync` for the additive `429` responses | frontend (Vchun-Lead, Mac) | 6 merged | owned by the frontend plan | owned by the frontend plan | Done (fe#53) |
| 7 | [Container images](./phase-07-container-images.md) | backend | 6; O-15 | `feature/container-images` | `build(docker): add pinned container images for the api and ingestion hosts` | Done (be#40) |
| 8 | [Compose stack rehearsal](./phase-08-compose-stack-rehearsal.md) | backend | 3, 7; Q13 answered | `feature/compose-production-stack` | `feat(deploy): add the production compose stack for the HP host` | Done (be#41) |
| 9 | [Backups and restore](./phase-09-backups-and-restore.md) | backend | 8 | `feature/postgres-backups` | `feat(deploy): back up postgres nightly and verify restores weekly` | Done (be#42) |
| 10 | [Release scripts and units](./phase-10-release-scripts-and-units.md) | backend | 9; O-15 | `feature/release-scripts-and-units` | `feat(deploy): deploy tagged releases and supervise the stack with systemd` | Done (be#43) |
| 11 | [Sign-in check and host audit](./phase-11-sign-in-check-and-host-audit.md) | backend | 10 | `feature/sign-in-check-and-host-audit` | `feat(deploy): add the production sign-in check and the host audit timer` | Done (be#44) |
| 12 | [Release v0.3.0](./phase-12-release-v0-3-0.md) | backend | 4–11, 6a; Q5 answered | `release/0.3.0` | `chore(release): 0.3.0` | Done (be#45, v0.3.0; back-merge be#46) |
| 13 | [First production deploy and tunnel](./phase-13-first-production-deploy-and-tunnel.md) | backend (runbook PR), HP runtime | 3, 12; Q2, Q3, Q11, Q17 answered | `docs/production-hosting-runbook` | `docs(deploy): record the production tunnel and sign-in setup` | Done (live on HP at v0.3.3 via be#47/49/51; runbook be#54 merged; O-14 passed 2026-11-25 23:54 +07) |
| 14 | [Reboot test and handover](./phase-14-reboot-test-and-handover.md) | workspace | 13, 6a | `docs/hp-hosting-live` | `docs: record the HP production host as live` | Done (O-13 passed 2026-11-26 00:04 +07, ~10 s recovery; docs/hp-hosting-live) |

### Execution order for HP-BE-Orchestrator

```text
1                         spike (containers stopped at the end)
2, 3                      2 is a workspace docs PR; 3 is owner steps plus a report. Serial (one worker)
4 -> 5 -> 6               backend code, one PR each; tell Vchun-Lead before 6 starts (6a follows its merge)
7 -> 8 -> 9 -> 10 -> 11   backend deploy files, strictly serial; 8 needs 3's firewall rules for its LAN check
12                        after 4-11 and 6a; owner agrees to the merge into main (O-12)
13                        after 3 and 12; production secrets (O-2) only here; the stack stays running from here on
14                        after 13 and 6a; reboot (O-13)
```

One backend worker at a time (about 7.4 GB RAM; 4.1 GiB available with agents running and no stack). Phases 1 and 4–11 stop what they started, always by their own non-production project name. From phase 13 the production stack runs permanently, with about 1.6 GiB expected and 3.3 GiB at the limits. Phase 13 records the measured `MemAvailable`, and the lead updates the HP worker rule from it.

## Roles

| Role | Does | Never does |
|---|---|---|
| vchun-lead-hp | Reviews every PR, approves the ADR under the owner's decision, escalates owner steps, owner questions and CORE-16 items, writes milestones, keeps `PROTOCOL-HP.txt` | Owner steps |
| HP-BE-Orchestrator | Dispatches one worker per phase with this plan and the phase file | Edits product files, commits |
| Worker (visible pane) | Executes one phase in its own worktree, runs validation, hands off with the status block, output, changed files and a PR body draft | Commits, pushes, merges, `.policy/` edits, reading secret values, sudo, owner steps, anything on project `ariadnev-feed` before phase 13 |
| HP-BE-Git | The only committer: branch, Conventional Commit, PR with the phase's title, CI, squash-merge into `develop`; merge commits in phase 12 | Content changes beyond conflict resolution |
| Owner | The steps below, the agreements and the open questions | |

CORE-08: no plan IDs, phase numbers or rule codes in code, file names, test names, comments, migration names or commits. CORE-03: no AI tool named in commits. AGENT-01: `ak-docs-seeker` before pins, `ak-debug` before fixing an unexplained failure.

## Owner-only steps

The lead escalates each one as `RUN-HP/escalations/e-<n>.md` with exactly the text below. Values are never pasted into chat or files. Listed in the order they occur.

Completed and verified:
- 2026-11-24: `O-1`, `O-15`, `O-8a`, `O-8b`, `O-8c`, `O-9`, `O-11`, `O-16`, `O-4a`, `O-6a`, `O-6b`, `O-7a`, and `O-12` (pre-granted owner agreement `"đồng ý release backend 0.3.0 vào main nha"`).
- 2026-11-25: `O-2`, `O-4b`, `O-5`, `O-6c`, `O-7b`, and `O-7c`, plus pre-granted hotfix/CI agreements (`pm-order-pregranted-until-plans-done.md`). `O-14` (`+ O-3c`, `sign-in-check.sh`) passed at `23:54 +07` (`token_http=200`, `me_http=200`, `revoke_http=200`, `githubLogin=bavanchun`).
- 2026-11-26: `O-13` (real reboot + LUKS unlock) passed (`00:04:27` unlock -> `00:04:37` tunnel registered, ~10 s recovery), and the owner's phone health check passed (`00:19 +07`, `https://feed-api.ariadnev.com/v1/health` answered from phone). Nothing else from the owner is pending for this plan (`O-10` router check deferred until owner is on home LAN).

| Id | Phase | Step | Exact command or click path |
|---|---|---|---|
| O-1 | 1 | Answer the spike's exec-grant requests | In your own terminal: `ak secrets approve`, and answer **Allow once** to each request for a ref starting `ARIADNEV_SPIKE_PROBE`, program `/usr/bin/docker`, purpose `ariadnev-feed-spike` |
| O-15 | 2 (deadline: before phase 7) | Agree to the CORE-16 items C1 and C2 | Reply in the session: "I agree to the backend ci.yml changes C1 and C2" |
| O-8a | 3 | Show the firewall state (read-only) | `sudo ufw status verbose && sudo iptables -S INPUT \| head -20 && sudo iptables -S FORWARD \| head -12 && sudo iptables -S DOCKER-USER && sudo iptables -S ufw-user-forward` |
| O-8b | 3 | Stop stack containers from opening connections to the LAN, the tailnet and link-local addresses | `sudo ufw route deny from 172.30.224.0/19 to 192.168.0.0/16 && sudo ufw route deny from 172.30.224.0/19 to 10.0.0.0/8 && sudo ufw route deny from 172.30.224.0/19 to 100.64.0.0/10 && sudo ufw route deny from 172.30.224.0/19 to 169.254.0.0/16 && sudo ufw status numbered` (the lead checks it against the O-8a output before escalating; if `FORWARD` shows Tailscale's chain ahead of `DOCKER-USER`, the lead escalates the one corrected command instead and says why) |
| O-8c | 3 | Close LocalSend on the LAN (only if the owner answers Q12 "close") | `sudo ufw delete allow 53317/tcp && sudo ufw delete allow 53317/udp && sudo ufw status verbose` |
| O-9 | 3 | Check SSH authentication settings (read-only) | `sudo sshd -T \| grep -Ei '^(passwordauthentication\|kbdinteractiveauthentication\|permitrootlogin\|pubkeyauthentication) '` (expected `no`, `no`, `no` or `prohibit-password`, `yes`; otherwise the lead escalates the drop-in command in phase 3) |
| O-10 | 3 | Confirm the router forwards nothing to HP | Router admin page `http://192.168.1.1` → NAT / Port forwarding (or Virtual server): no rule for `192.168.1.97` → UPnP: Off → Save |
| O-11 | 3 | Install the Arch security advisory checker | `sudo pacman -S --needed arch-audit` |
| O-16 | 3 | Confirm two-factor authentication on GitHub and Cloudflare | Reply in the session: "2FA is on for GitHub and Cloudflare" |
| O-3 | 8, 10, 13 and every deploy | Answer the deploy's exec-grant requests | In your own terminal while the deploy waits: `ak secrets approve`, and answer each request for program `/usr/bin/docker` with purpose `ariadnev-feed-deploy` (production) or `ariadnev-feed-rehearsal` with the answer chosen in Q13 (recommended **Allow for a while**) |
| O-12 | 12 | Agree to merge `release/0.3.0` into `main` (CORE-05), and press Merge unless a pre-granted agreement is recorded (GIT-04) | Reply in the session: "I agree to merge release/0.3.0 into main" |
| O-2 | 13 | Generate and store the production passwords and certificates (prints ref names only) | `bash ~/srv/ariadnev-feed/source/deploy/hp/provision-secrets.sh --prefix ARIADNEV_PROD_ --environment production` (with `source` checked out detached at `v0.3.0`) |
| O-7a | 13 | Create the production GitHub OAuth App | github.com → Settings → Developer settings → OAuth Apps → New OAuth App → Application name `AriadnevFeed`, Homepage URL `https://feed.ariadnev.com`, Authorization callback URL `https://feed-api.ariadnev.com/v1/connect/github/callback` → Register application → Generate a new client secret |
| O-7b | 13 | Store the production GitHub OAuth client ID | `ak secrets set ARIADNEV_PROD_GITHUB_CLIENT_ID --environment production` (paste at the hidden prompt) |
| O-7c | 13 | Store the production GitHub OAuth client secret | `ak secrets set ARIADNEV_PROD_GITHUB_CLIENT_SECRET --environment production --kind api_key` (paste at the hidden prompt) |
| O-4a | 13 | Create the Cloudflare Tunnel and copy its Docker connector token | Cloudflare dashboard → Networking → Tunnels → Create a tunnel → Cloudflared → name `ariadnev-feed-hp` → Save → under "Install and run connectors" pick Docker and copy only the `eyJ…` token |
| O-4b | 13 | Store the Cloudflare Tunnel token | `ak secrets set ARIADNEV_PROD_CLOUDFLARE_TUNNEL_TOKEN --environment production --kind token` (paste at the hidden prompt) |
| O-5 | 13 | Publish the API hostname (also creates the proxied DNS record) | Same tunnel → Routes → Add route → Published application → Subdomain `feed-api`, Domain `ariadnev.com`, Path empty, Service type `HTTP`, URL `api:8080` → Save (if spike step 11 shows service names do not resolve for cloudflared, the lead escalates the same path with URL `172.30.250.20:8080` instead) |
| O-6a | 13 | Bypass cache for `feed-api.ariadnev.com` only | Cloudflare dashboard → ariadnev.com → Caching → Cache Rules → Create rule → name `feed-api bypass`, "Hostname equals `feed-api.ariadnev.com`", Cache eligibility "Bypass cache" → Deploy |
| O-6b | 13 | Redirect HTTP to HTTPS for `feed-api.ariadnev.com` only | Cloudflare dashboard → ariadnev.com → Rules → Redirect Rules → Create rule → template "Redirect from HTTP to HTTPS" → filter "Hostname equals `feed-api.ariadnev.com`" → Deploy |
| O-6c | 13 | Zone-wide minimum TLS 1.2 (only if the owner answers Q17 "yes"; affects every hostname on `ariadnev.com`) | Cloudflare dashboard → ariadnev.com → SSL/TLS → Edge Certificates → Minimum TLS Version → TLS 1.2 |
| O-3c | 13 | Answer the sign-in check's exec-grant request | In your own terminal: `ak secrets approve`, and answer **Allow once** to the request for ref `ARIADNEV_PROD_WEB_CLIENT_SECRET`, program `/usr/bin/curl`, purpose `ariadnev-feed-sign-in-check` |
| O-14 | 13 | Sign in once with a real GitHub account on the public host | Run `bash ~/srv/ariadnev-feed/current/deploy/hp/sign-in-check.sh` (one-off check against a fresh code), open the URL it prints, approve on GitHub, and paste the final address-bar URL at its hidden prompt |
| O-13 | 14 | Reboot test | `systemctl reboot`, then type the LUKS passphrase at the console |

Re-approval triggers for O-3 (F3):
- an allow that expired (24 h for "Allow for a while");
- a new caller fingerprint (an agent CLI update, or a different caller such as the owner's shell versus an agent pane);
- a docker package update that changes `/usr/bin/docker`'s hash;
- a different project slot. The scripts always pass the same `--project`, so new release directories create no new slot; the spike confirms this.

Boot never needs approvals.

## CORE-16 items (need owner agreement, O-15)

| Id | Phase | Change |
|---|---|---|
| C1 | 7 | Backend `ci.yml`: new job `images` that builds both Dockerfile targets (no push, no secrets) and checks the image user, the probe's refusal of non-loopback URLs and the absence of key or dotenv files; added to `required.needs` |
| C2 | 10 | Backend `ci.yml`: new job `deploy-scripts` that installs shellcheck 0.11.0 by checksum, lints `deploy/hp/**/*.sh` and runs **`bash deploy/hp/tests/run.sh --static`** only: compose config, digest and port assertions, fixture-repository tag tests, and unit verification against a temporary home with stub executables. The `--host` suite (ak, containers, real units) runs on HP, and its output goes in the PR body (F12). Added to `required.needs` |

No ruleset change and no workspace workflow change. If refused, the phase runs the same commands locally and the lead records the gap.

## Coverage of the order and the smoke gaps

| Order bullet or smoke gap | Phases |
|---|---|
| ADR amending ADR 0013 and Stage 9: HP runtime, self-hosted PG18 + pgvector with backups, standard containers, what stays for a VPS | 2 |
| Container images by digest, built in CI or on HP; compose stack with healthchecks and volumes | 7, 8 (gaps 2, 6) |
| Production configuration: Production environment, forwarded headers, HTTPS issuer, redirect URIs and CORS, rate limits, only the API exposed | 4, 5, 6, 8 (gaps 1, 3) |
| Secrets in the ak vault, injected without echo; never in compose files, git or `~/.aspire` | 5, 8, 10, 13 (gap 4) |
| cloudflared tunnel, no inbound ports, DNS record | 13 (gap 1) |
| systemd user units, restart on failure, start after reboot, reboot test | 10, 14 (gap 5) |
| Postgres backups (scheduled dump and restore test), log and metrics retention, runbook EN+VI | 8, 9, 10, 13 (gap 6) |
| Security review: threat model, ufw, SSH, security updates, attacker reach | 3, 11, 13 |
| Release flow from tags with a script, v0.2.0 first | 10, 12, 13 (Q5: v0.3.0 first) |
| Capacity: otel-lgtm about 840 MB; limits and retention | 1, 8, 13 (gap 7) |
| OAuth callback not localhost; dedicated OAuth App | 4, 13 (gap 3) |
| Backup files owned by root in the AppHost path | 9 |

## Pinned versions

Looked up 2026-11-24 from the Docker Hub tag API, MCR manifests (`Docker-Content-Digest`), the .NET release metadata (10.0.15, 2026-11-10, security release, SDK 10.0.404) and the cloudflared GitHub releases (2026.11.2, 2026-11-23). The red-team review re-confirmed the index digests. Each phase re-checks them with `ak-docs-seeker` before pinning (CORE-09).

| Image | Tag | Index digest | Licence (tier) |
|---|---|---|---|
| `mcr.microsoft.com/dotnet/sdk` | `10.0.404` | `sha256:8c6edfb26c85153f236d26efebd9ad349aec403583f343f201ee67838b23658d` | MIT (build and check tool) |
| `mcr.microsoft.com/dotnet/aspnet` | `10.0.15-noble-chiseled-extra` | `sha256:cae5b962bfb786606def03d250c6a645cc98839095c89e806e4bd8978a68115b` | MIT (standalone) |
| `pgvector/pgvector` | `0.8.7-pg18` | `sha256:38681dc6eaf55308e2a4c6de392d131652dcfac70e1263e35cd9b5ea3fe39782` | PostgreSQL (standalone) |
| `rabbitmq` | `4.3.7` | `sha256:6c988780c85e08b7f12395973b89bda8fb3fe2f656498a74b1479a37f9903e48` | MPL-2.0 (standalone) |
| `valkey/valkey` | `9.2.0` | `sha256:1c2b25b09f354c66fe994733acdf12fcfd4bdf6f3bd92b88a93a70378d884056` | BSD-3-Clause (standalone) |
| `grafana/otel-lgtm` | `0.41.1` | `sha256:1b852b77d7bcadb7699bfe7c78a51d059dff85168de674728cf7abf4474645e5` | Apache-2.0; bundles AGPL-3.0 Grafana, Loki, Tempo (standalone, unmodified) |
| `cloudflare/cloudflared` | `2026.11.2` | `sha256:55c7e3e8d89d5e8d20b75a82f3602cbf98e06db406e73e282073cfdc5a9a3af6` | Apache-2.0 (standalone) |

Tool: shellcheck 0.11.0 (GPL-3.0-only), `shellcheck-v0.11.0.linux.x86_64.tar.xz` sha256 `8c3be12b05d5c177a04c29e3c78ce89ac86f1595681cab149b65b97c4e227198`. Host: Docker 29.9.2, Compose 5.6.1, systemd 262, ak 3.3.0-beta.3.

## Secrets (names only)

`deploy/hp/secret-refs.txt` is the single source. Each line holds the compose variable, the ref suffix, the services and `required` or `optional`. A ref is the prefix plus the suffix: `ARIADNEV_PROD_` in production (environment `production`) or `ARIADNEV_REHEARSAL_` in rehearsal (environment `development`). Compose variables are named `DEPLOY_<suffix>`.

- **Required suffixes:** `POSTGRES_SUPERUSER_PASSWORD`, `POSTGRES_APP_PASSWORD`, `PLATFORM_CONNECTION_STRING`, `RABBITMQ_PASSWORD`, `BROKER_CONNECTION_STRING`, `VALKEY_PASSWORD`, `VALKEY_CONNECTION_STRING`, `WEB_CLIENT_SECRET`, `IDENTITY_SIGNING_PFX`, `IDENTITY_SIGNING_PFX_PASSWORD`, `IDENTITY_ENCRYPTION_PFX`, `IDENTITY_ENCRYPTION_PFX_PASSWORD`, `DATA_PROTECTION_PFX`, `DATA_PROTECTION_PFX_PASSWORD`.
- **Optional suffixes:** `GITHUB_CLIENT_ID`, `GITHUB_CLIENT_SECRET`, `CLOUDFLARE_TUNNEL_TOKEN`.
- **During a certificate rollover only:** `IDENTITY_SIGNING_PFX_PREVIOUS`, `IDENTITY_SIGNING_PFX_PREVIOUS_PASSWORD`, `IDENTITY_ENCRYPTION_PFX_PREVIOUS`, `IDENTITY_ENCRYPTION_PFX_PREVIOUS_PASSWORD`, `DATA_PROTECTION_PFX_PREVIOUS`, `DATA_PROTECTION_PFX_PREVIOUS_PASSWORD`.

The AppHost's development refs (`ARIADNEV_WEB_CLIENT_SECRET`, `GITHUB_OAUTH_CLIENT_ID`, `GITHUB_OAUTH_CLIENT_SECRET`) are never used by either project.

## Acceptance criteria

- [x] ADR `0032` accepted. It states every residual risk of F6, F14, F22 and F24 and the recorded answers to Q1–Q18 (including Q2, Q3, Q6 and Q11), plus Phase 1 spike fallback findings (Compose `read_only: false` on secret-taking services and ephemeral `ak secrets bundle`). ADRs 0008, 0013 and 0027 are amended (0027 explicitly on certificate rotation). Stage 9, the overview and DEP-04 are updated. All in EN+VI, with parity and docs checks green. (`ws#34` + `docs/hp-hosting-live` adding `docker/compose` `v5.6.1` to DEP-04.)
- [x] Integration tests in Production prove:
  - the trusted `/32` makes discovery advertise `https`, and other senders' forwarded headers are ignored;
  - secrets load from key-per-file;
  - current and previous certificates load, a previous Data Protection certificate still decrypts the old key ring, and an encrypted key ring is written;
  - the rate-limit keys work as decided, and `429` comes with `Retry-After` and the RateLimit fields;
  - bearer `401` carries `Cache-Control: no-store`.
  (`be#36`, `be#37`, `be#38` merged; 270/270 tests green at `v0.3.0` gate.)
- [x] Images build in CI (if C1 is agreed) and on HP. They run as non-root, and their base images are pinned by digest. (`be#40` CI `images` job + HP `v0.3.0`–`v0.3.3` builds.)
- [x] The rehearsal stack runs healthy in the production container shape. DNS and GitHub are reachable from `edge`. `192.168.1.1` is unreachable from every stack network. Only `127.0.0.1:13100` (rehearsal) or `127.0.0.1:13000` (production) is published. (`reports/hosting-evidence.md` sections 1–2.)
- [x] Nightly verified dumps (mode 0600, owned by the user) are kept with retention, and the weekly restore check passes. (`ariadnev-feed-backup.service` and `ariadnev-feed-restore-check.service` verified `Result=success`.)
- [x] Rehearsal of one password rotation and one certificate rollover passes and is documented. (`be#41` rehearsal + `backend/docs/runbooks/hosting-on-hp.md` in `be#54`.)
- [x] `deploy-release.sh v0.3.0` deploys from the tag only, backs up whenever the database volume exists, refuses to migrate without a verified dump, records whether migrations ran, and respects `state/public-enabled`. `rollback.sh` works even when the previous images were pruned. (`be#43`, `be#47`, `be#49`, `be#51`.)
- [x] From outside the home network (the Mac over the Internet, a phone on mobile data): `https://feed-api.ariadnev.com/v1/health` answers 200 and `/v1` answers HAL-FORMS. Readiness, Scalar and OpenAPI answer 404. (Verified externally from Mac over HTTPS and from owner's phone on 2026-11-26 00:19 +07.)
- [x] The owner signs in with GitHub on the public host; the sign-in check gets `/v1/me` 200 with the owner's login and prints no token. (`O-14` passed 2026-11-25 23:54 +07: `token_http=200`, `me_http=200`, `revoke_http=200`, `githubLogin=bavanchun`.)
- [x] Kill switch drill: after `tunnel-off.sh` and a redeploy, the public health check still fails, and after `tunnel-on.sh` it answers again. (Verified on `v0.3.3`.)
- [x] Reboot test: after `systemctl reboot` and the LUKS passphrase, without the desktop session and without any vault release, the public health check answers 200 within 5 minutes. (`O-13` passed 2026-11-26 00:04 +07: ~10 s from LUKS unlock to tunnel registration; `Class=manager` started at `00:04:30` before Wayland session at `00:04:32`; zero `ak` boot releases.)
- [x] Security review with threat model and attacker reach, ufw route rules active, sshd checked, arch-audit installed, host audit timer running (updates, certificate expiry, lid, idle and power-save checks). (`reports/security-review.md`, `O-8a`–`O-9`, `O-11`, `O-16`, `ariadnev-host-audit.service` `overall_status: ok`; `O-10` router check deferred as non-blocking until owner is on home LAN.)
- [x] The runbook covers start, stop, update to a tag, rollback, backup, restore, rotation per secret class, the kill switch, reboot and the safety rules, in EN+VI. (`be#54` merged into backend `develop`.)
- [x] Milestones: plan ready and reviewed, stack running privately (rehearsal), public URL live, reboot test passed. (`e-milestone-plan-public-host-ready.md`, `e-milestone-hp-stack-private.md`, `e-milestone-hp-public-live.md`, `e-milestone-hp-reboot-passed.md`.)

## Risks

| Risk | Mitigation | Phase |
|---|---|---|
| Env-sourced Compose secrets cannot be copied into a read-only root filesystem | Spike step 2 tests the exact shape. Fallback: `read_only: false` only on services that take secrets, recorded in the threat model | 1, 8 |
| Exec grants expire or stop matching | Fixed `--project` and `--purpose`; O-3 says how to answer; `preflight.sh` warns; boot never needs grants | 1, 8, 10, 13 |
| Production DB destroyed by a test or clean-up command | Safety rules above; `lib.sh` refuses teardown of `ariadnev-feed`; separate project names | 8–14 |
| A container compromise reaches the LAN or tailnet | O-8b route rules, checked from inside every network in phases 3, 8 and 13; if declined, the ADR says so plainly | 3, 8, 13 |
| HP holds the whole synced vault while facing the Internet | Owner's explicit choice (Q11), recorded in the ADR and threat model | 2, 3 |
| A migration the previous release cannot read | Backup before every migration; rollback prints the restore path; expand-then-contract in the runbook (Q18) | 10, 13 |
| The conformance gate turns red after the OpenAPI change | Phase 6a (`api:sync`) right after phase 6; phases 12 and 14 depend on it | 6, 6a |
| Certificates expire | Host audit fails 60 days before expiry; rollover rehearsed | 5, 8, 11 |
| LUKS, power, Wi-Fi and battery availability | Accepted residual risk, runbook; preflight and audit check sleep settings | 2, 10, 11 |
| Memory pressure with workers and the stack | `oom_score_adj` for Postgres, measured headroom, the no-build-during-deploy rule | 8, 13 |

## Open questions

All are in the [plan writer report](./reports/plan-writer-report.md#open-questions-and-recommendations), with recommendations and the phase each one blocks. The lead escalates them. Blocking:

| Before phase | Questions |
|---|---|
| 2 | Q1, Q11 |
| 3 | Q12 |
| 5 | Q16 |
| 6 | Q14 |
| 8 | Q13 |
| 12 | Q5 |
| 13 | Q2, Q3, Q17 |
