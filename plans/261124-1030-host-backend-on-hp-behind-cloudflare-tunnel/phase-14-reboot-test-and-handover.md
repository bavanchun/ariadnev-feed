---
phase: 14
title: "Phase 14: Reboot test and handover"
status: completed
priority: P1
effort: 0.5d
dependencies: [13, "6a"]
repo: workspace
branch: docs/hp-hosting-live
pr_title: "docs: record the HP production host as live"
---

# Phase 14: Reboot test and handover

## Overview

Prove outcome 4 with a real reboot: after `systemctl reboot` and the LUKS passphrase, the stack and the tunnel come back by themselves, with no `ak` call and no desktop login, and the public URL answers within 5 minutes. Then record the host as live in the workspace docs and commit the plan's reports.

## Context

- Read: `plan.md`, phase 13's milestone, the backend runbook "Boot and supervision" section.
- Entry conditions: phase 13 complete (`v0.3.0` live with `state/public-enabled` present); phase **6a** (`api:sync` in `frontend`) merged so `bash scripts/check-conformance.sh` is green (F11).
- SDDM autologin starts a desktop session after the LUKS unlock. The test must show that the stack does not depend on it: the user units start under the linger user manager and their `ActiveEnterTimestamp` comes before the session's start time, or the test is repeated with the session logged out (owner's choice).
- The LUKS prompt means the owner must be at the console. This is the accepted residual risk.
- Safety rule (F5): never run `down -v`, `volume rm/prune`, `system prune` or any test/rehearsal project on `ariadnev-feed`.

## Skills

`ak-test`, `ak-docs`, `ak-code-review`.

## Implementation steps

1. **Before (agent):** record `cat ~/srv/ariadnev-feed/state/deployed-tag`, `test -f ~/srv/ariadnev-feed/state/public-enabled`, `docker compose -p ariadnev-feed ps`, `systemctl --user is-active ariadnev-feed{,-tunnel}.service`, and the time. Confirm no worker, AppHost or image build is running (F23).
2. **OWNER-ONLY O-13 (parked while owner is away from HP — needs the owner at the HP machine):** `systemctl reboot`, then type the LUKS passphrase at the console. Note the time the passphrase was entered.
3. **From the Mac (lead):** poll `curl -s -o /dev/null -w '%{http_code}\n' https://feed-api.ariadnev.com/v1/health` every 15 s. Record the first `200` and the elapsed time from the passphrase.
4. **After (agent, once HP is back on Tailscale):**
   - `systemctl --user show ariadnev-feed.service ariadnev-feed-tunnel.service -p ActiveState -p ActiveEnterTimestamp -p NRestarts`
   - `loginctl show-session $(loginctl list-sessions --no-legend | awk '$3=="'"$USER"'"{print $1; exit}') -p Timestamp`
   - `journalctl --user -b -u ariadnev-feed.service -u ariadnev-feed-tunnel.service --no-pager | tail -50`
   - `ak secrets audit` shows no release at boot time (the boot path used no vault)
   - `docker compose -p ariadnev-feed ps --format '{{.Service}} {{.Health}}'`: all healthy; data present (`/v1/feed/items?limit=1` from the Mac returns the same newest item as before)
   - `systemctl --user list-timers 'ariadnev-*'`: backup, restore-check and host-audit timers scheduled
5. **Milestone (lead):** `RUN-HP/escalations/e-milestone-hp-reboot-passed.md` with steps 1–4.
6. **Workspace docs (worker)** on branch `docs/hp-hosting-live`:
   - `docs/roadmap/roadmap.md` "Current stage status": "Backend hosting on HP: live since <date> (`v0.3.0`, ADR 0032); Stage 9 launch gates (load scenarios, legal review) still open".
   - If any residual-risk line in the accepted hosting ADR (`docs/adr/0032-host-the-backend-on-the-owners-machine.md`, EN+VI) changed during phase 13 or after the reboot test, update it with the recorded answers.
   - Commit `reports/security-review.md` (phase 3, if not already committed in phase 2), `reports/release-0.3.0.md` (phase 12), a new `reports/hosting-evidence.md` (evidence of phases 8, 13 and 14, names and statuses only), and the plan status fields set to `completed`.
   - Vietnamese copies of the roadmap and any updated ADR lines (with refreshed `source_sha256`).
7. Validation, `ak-code-review`, hand-off. HP-BE-Git opens the PR into workspace `develop`.

## Files owned (workspace)

`docs/roadmap/roadmap.md` (status line), `docs/vi/roadmap/roadmap.md`, `docs/adr/0032-host-the-backend-on-the-owners-machine.md` (if any residual-risk line changes) and its `docs/vi/adr/` translation, `plans/261124-1030-host-backend-on-hp-behind-cloudflare-tunnel/**` (reports and status fields).

## Roles and hand-off

End with the status block, the evidence, the changed files and the PR body draft. The stack keeps running.

## Validation

```bash
bash .policy/check-docs-parity.sh .
bash scripts/check-docs.sh
bash scripts/check-conformance.sh
lefthook run pre-commit
```

## Risks

| Risk | Mitigation |
|---|---|
| The stack does not come back | Read `journalctl --user -b`; `ak-debug` before any fix; fix through a backend `bugfix/*` PR and a patch tag, then repeat the test. Never run `down -v` on `ariadnev-feed` (F5). Meanwhile, start it by hand with `systemctl --user start ariadnev-feed.service` |
| Docker restarts the containers before the unit, and the unit then fails on `start` | `docker compose start` on running containers is a no-op; the health gate passes; covered in phase 10 step 3 |

## Rollback

Docs only. If the reboot test fails, the milestone is not written and phase 14 reports `BLOCKED` with the journal excerpt.
