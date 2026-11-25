---
phase: 11
title: "Phase 11: Sign-in check and host audit"
status: completed
priority: P1
effort: 0.5d
dependencies: [10]
repo: backend
branch: feature/sign-in-check-and-host-audit
pr_title: "feat(deploy): add the production sign-in check and the host audit timer"
---

# Phase 11: Sign-in check and host audit

## Overview

Add the two remaining operations tools separated out for worker sizing (F17): `sign-in-check.sh`, which lets the owner prove production GitHub sign-in without printing tokens, and the weekly `host-audit` script and timer, which checks OS security advisories, 60-day certificate expiry in vault metadata (F9), and notebook sleep settings (F22). Both extend `deploy/hp/tests/run.sh`, so the CI `deploy-scripts` job from phase 10 covers them automatically.

## Context

- Read: `plan.md` (Target runtime, Owner-only steps O-3c, O-11, O-14), `reports/red-team-review.md` (F3, F9, F12, F18, F22), phase 10 scripts and unit verification harness.
- `sign-in-check.sh` calls `ak secrets run` with a fixed `--project ~/srv/ariadnev-feed` and `--purpose ariadnev-feed-sign-in-check` on `/usr/bin/curl` (owner step O-3c, split from `/usr/bin/docker`, F3).
- If `feed.ariadnev.com/auth/callback` is already live behind the frontend BFF when O-14 runs, the browser hits the BFF first and consumes the one-time authorization code (`invalid_grant`). The script and runbook state this (F18).

## Skills

`ak-cook`, `ak-worktree`, `ak-docs-seeker` (curl `--variable` and `--expand-*`, systemd user timers), `ak-security`, `ak-vault`, `ak-test`, `ak-code-review`.

## Requirements

1. **`deploy/hp/sign-in-check.sh`** (owner runs it, step O-14):
   - Create a PKCE S256 verifier and challenge in memory (`set -euo pipefail`, `umask 077`, no tracing) and print the authorize URL (`client_id=ariadnev-feed-web`, `redirect_uri=https://feed.ariadnev.com/auth/callback`, scopes `openid profile offline_access api`, random `state`).
   - Read the final browser URL at a hidden prompt (`read -rs`), validate `state` and refuse any callback containing `error=`.
   - Exchange the code with `ak secrets run --project ~/srv/ariadnev-feed --purpose ariadnev-feed-sign-in-check --env WEB_CLIENT_SECRET=ARIADNEV_PROD_WEB_CLIENT_SECRET -- /usr/bin/curl --variable %WEB_CLIENT_SECRET --expand-user 'ariadnev-feed-web:{{WEB_CLIENT_SECRET}}' …`, writing the response to a mode 0600 file under `$XDG_RUNTIME_DIR`. If `/v1/connect/token` returns `invalid_grant`, print an explicit note explaining either code expiry or a live BFF callback consuming the code first (F18).
   - Call `/v1/me` with the bearer token read from a mode 0600 header file (never on the command line). Print only the HTTP statuses, `githubLogin` and token lifetimes. Revoke the refresh token, then shred all temporary files (`trap`). Never print a token, code or secret.
2. **`deploy/hp/host-audit.sh` and `deploy/hp/systemd/ariadnev-host-audit.{service,timer}`** (weekly, `Persistent=true`, no sudo):
   - Run `checkupdates` and, when installed (owner step O-11), `arch-audit --upgradable`.
   - **Certificate expiry (F9):** inspect metadata only (`ak secrets get <ref> --json` / `ak secrets list --json` for `ARIADNEV_PROD_*` certificates, never `--reveal`) and fail if any configured current certificate expires within 60 days.
   - **Notebook availability settings (F22):** verify logind ignores the lid switch, no idle sleep daemon is active, and `wlo1` Wi-Fi power save is off.
   - Write non-secret statuses and dates to `state/host-audit.txt` and exit non-zero when security advisories, a certificate expiring within 60 days, or sleep-setting drift exist, so `systemctl --user --failed` surfaces it.
3. **Tests** (extending `deploy/hp/tests/run.sh`):
   - `--static` (CI-safe, F12): `sign-in-check.sh` validates `state` and refuses a callback URL with an `error=` parameter (fed via here-string, no network); `host-audit.sh` fails on a mocked certificate metadata JSON expiring within 60 days and passes beyond 60 days; `systemd-analyze --user verify` against the temporary `HOME` with stub executables includes `ariadnev-host-audit.{service,timer}`; `shellcheck` covers both scripts.
   - `--host` (HP only): runs `host-audit.sh` locally (checks OS/lid/idle/Wi-Fi checks cleanly when no production certificate refs exist yet).
4. **Runbook** sections "Host audit" and "Sign-in check" (O-3c curl grant, O-14 one-off check and BFF callback note, 60-day certificate alarm, notebook sleep checks). Vietnamese copy.

## Files owned (backend)

`deploy/hp/{sign-in-check,host-audit}.sh`, `deploy/hp/systemd/ariadnev-host-audit.{service,timer}`, `deploy/hp/tests/**`, runbook sections named above and `docs/vi/runbooks/hosting-on-hp.md`.

## Implementation steps

1. Worktree, branch `feature/sign-in-check-and-host-audit`.
2. Write `sign-in-check.sh`, `host-audit.sh`, the two units, and extend `run.sh` (`--static` and `--host`).
3. Run `run.sh --static`, `run.sh --host`, and `shellcheck`.
4. Update the runbook and Vietnamese translation, `ak-security`, `ak-code-review`, hand-off.

## Roles and hand-off

Worker never runs owner steps, never touches project `ariadnev-feed`, and never prints values. Leave changes uncommitted. HP-BE-Git opens the PR into backend `develop`. End with the status block, validation output, changed files and the PR body draft.

## Validation

```bash
cd backend
bash deploy/hp/tests/run.sh --static
bash deploy/hp/tests/run.sh --host
shellcheck deploy/hp/*.sh deploy/hp/tests/*.sh
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
systemctl --user list-unit-files 'ariadnev-*' --no-legend | wc -l   # 0
```

## Risks

| Risk | Mitigation |
|---|---|
| `O-14` races a live BFF on `feed.ariadnev.com/auth/callback` | One-off check against a fresh code before BFF cutover; explicit `invalid_grant` message (F18) |
| A certificate expires silently after 730 days | Weekly `host-audit.sh` fails 60 days before expiry (F9) |

## Rollback

Revert the squash commit. No units are installed on HP until phase 13.
