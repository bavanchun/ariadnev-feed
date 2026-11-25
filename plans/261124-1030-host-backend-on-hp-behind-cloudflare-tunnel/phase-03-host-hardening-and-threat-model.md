---
phase: 3
title: "Phase 3: Host hardening and threat model"
status: completed
priority: P1
effort: 0.5d
dependencies: [1]
repo: none (report in this plan's reports/); owner sudo steps on HP
branch: none (committed with phase 2, refreshed in phase 14 if deferred steps complete)
pr_title: none
---

# Phase 3: Host hardening and threat model

## Overview

Before anything is exposed, write the threat model from the real host state and get the host controls in place. Those are the container egress rules, the LocalSend decision, the SSH check, the router check, the update cadence and the account check. Every privileged action is an owner step with one exact command. The worker never runs `sudo`. Checks that need a running stack happen later: the LAN-block check from the rehearsal stack in phase 8, and the full exposure checks in phase 13. Output: `reports/security-review.md`.

## Context

- Read: `plan.md` (Facts, Target runtime, Safety rules, Owner-only steps), `reports/runtime-spike.md` (steps 1, 2, 10, 11, 12), `reports/red-team-review.md` (F6, F7, F14), workspace `docs/rules/security.md`, ADR 0027.
- Host state from read-only files: ufw enabled with default `DROP` on INPUT; no rule for port 22; LocalSend `53317/tcp` and `53317/udp` allowed from anywhere (IPv4 and IPv6); DNS from `172.16.0.0/12` and `192.168.0.0/16` to `172.17.0.1:53` allowed; `DOCKER-USER` jumps to `ufw-user-forward`, then returns any private source. `ufw route` rules land in `ufw-user-forward`, which is evaluated first.
- Entry condition: the owner has answered **Q12** (LocalSend).

## Skills

`ak-security`, `ak-docs-seeker` (ufw route rules with ufw-docker, Tailscale's netfilter chains, `arch-audit`).

## Requirements

1. **Owner steps**, escalated one file each by the lead, with the owner's non-secret output pasted into the report:
   - **O-8a** (read-only firewall state). The lead checks the O-8b command against it: if Tailscale's `ts-forward` chain comes before `DOCKER-USER` in `FORWARD`, the lead escalates a corrected single command and says why.
   - **O-8b** (`ufw route deny` from `172.30.224.0/19` to the LAN, `10.0.0.0/8`, the tailnet range and link-local).
   - **O-8c** (close LocalSend), only if Q12's answer is "close".
   - **O-9** (sshd check). If a value is wrong, the lead escalates this single command, run only after a key-based login over Tailscale has been confirmed: `printf 'PasswordAuthentication no\nKbdInteractiveAuthentication no\nPermitRootLogin no\n' | sudo tee /etc/ssh/sshd_config.d/10-ariadnev-hardening.conf >/dev/null && sudo sshd -t && sudo systemctl reload sshd.service`.
   - **O-10** (router: no forwards, UPnP off).
   - **O-11** (`arch-audit`).
   - **O-16** (one line: the owner confirms 2FA on GitHub and Cloudflare).
2. **Container egress check (worker, after O-8b):** start a throwaway container from the SDK image on a scratch network `hardening-check` with subnet `172.30.236.0/24` (`docker network create`, removed afterwards). Check:
   - `curl -m 3 http://192.168.1.1/` fails;
   - `curl -m 3` to a tailnet peer address fails;
   - `curl -sSI https://github.com` succeeds;
   - DNS resolves.

   Record the results next to the spike's step 10 "before" results.
3. **Who reaches HP over the tailnet.** Record `tailscale status` (device names and owners only). State that SSH over Tailscale is decided by the tailnet ACL, not by ufw.
4. **Update cadence (Q4).** Arch has no unattended upgrades. The owner runs `sudo pacman -Syu` weekly, or the same day the host audit timer (phase 11) reports an advisory. After that, the owner re-answers O-3 if `docker` changed, and reboots for kernel updates using the runbook's reboot procedure. Never during a deploy.
5. **Threat model** in `reports/security-review.md`:
   - **Assets:** the production database (GitHub-linked accounts, feed data); OpenIddict and Data Protection keys; the web client secret, the GitHub OAuth secret and the tunnel token; **the owner's whole synced vault (428 items, passwordless keyring, readable by any process of the user)**; the owner's other data and devices on the LAN and tailnet.
   - **Entry points:**
     - the public hostname through Cloudflare to `api:8080` only;
     - the GitHub OAuth callback;
     - outbound feed fetching (SEC-03);
     - SSH over Tailscale;
     - LocalSend if left open;
     - the local user account, which agents also use;
     - the Cloudflare and GitHub accounts;
     - the supply chain (images by digest, NuGet lock files).
   - **Attacker reach:**

     | Starting point | Reaches |
     |---|---|
     | Internet | API routes only; management, readiness, OpenAPI and Scalar are not served in Production |
     | Compromised `api` | The data-network services with the app role, the edge network and egress to the Internet. Not the LAN or tailnet if O-8b is in place; the LAN and probably the tailnet if not. The host only through ufw INPUT, which allows only DNS from containers |
     | Compromised `ingestion` | The data network and the Internet; LAN and tailnet as for `api` |
     | Compromised `cloudflared` | The edge network: the API public listener; the LAN as for `api` |
     | The Cloudflare account | Can publish any address the connector can reach. O-8b limits that to the stack and the Internet |
     | A stolen tunnel token | Can run a rogue connector for the hostname; rotate it in the dashboard |
     | The LAN | LocalSend if open; nothing else |
     | A process of the HP user | Everything, including every production secret and the whole synced vault, because the `docker` group is root-equivalent (Q3, Q11) |
   - **Mitigations and residual risks** match the ADR. If `read_only` had to be relaxed (spike step 2), the threat model says on which services and why.

## Files owned

`plans/261124-1030-host-backend-on-hp-behind-cloudflare-tunnel/reports/security-review.md` (workspace, uncommitted until phase 14).

## Implementation steps

1. Write the threat model draft from the plan, the spike and the review.
2. Ask the lead to escalate O-8a, then O-8b (and O-8c if chosen), O-9, O-10, O-11 and O-16.
3. Run the requirement 2 check and record it. Remove the scratch network and container.
4. Hand off with the status block and the report. A finding that needs a repo change goes to the owning phase.

## Validation

```bash
docker network ls --filter name=hardening-check -q | wc -l   # 0 after clean-up
# owner-pasted after O-8b: sudo ufw status numbered shows four "DENY FWD" rules from 172.30.224.0/19
```

## Risks

| Risk | Mitigation |
|---|---|
| A route rule also blocks DNS or Internet egress | Requirement 2 checks both; rollback below |
| Tailscale's chains bypass `DOCKER-USER` | O-8a output read first; the corrected command is escalated |

## Rollback

Owner: `sudo ufw status numbered`, then `sudo ufw delete <number>` for each route rule added. For the SSH drop-in: `sudo rm /etc/ssh/sshd_config.d/10-ariadnev-hardening.conf && sudo systemctl reload sshd.service`.
