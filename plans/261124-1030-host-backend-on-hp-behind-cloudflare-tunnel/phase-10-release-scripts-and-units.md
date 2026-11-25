---
phase: 10
title: "Phase 10: Release scripts and units"
status: completed
priority: P1
effort: 1d
dependencies: [9]
repo: backend
branch: feature/release-scripts-and-units
pr_title: "feat(deploy): deploy tagged releases and supervise the stack with systemd"
---

# Phase 10: Release scripts and units

## Overview

Add the release flow, the persistent kill switch and the supervision units. `deploy-release.sh <tag>` deploys only a tag reachable from `origin/main`, backs up whenever the database volume exists, refuses to migrate without a verified dump from the same run, and records whether migrations ran. `rollback.sh` returns to the previous tag (rebuilding images if pruned) and prints the matching schema guidance. `tunnel-on.sh` and `tunnel-off.sh` own the persistent `state/public-enabled` marker so deploys and rollbacks never undo the kill switch. `systemd` user units start the existing containers at boot without reading the vault. CI checks the scripts statically (CORE-16 item C2).

## Context

- Read: `plan.md` (Target runtime, Safety rules, Owner-only steps, CORE-16), `reports/runtime-spike.md` (steps 1–6), phase 7's recorded image build peak memory (for `preflight.sh` threshold), phase 8 (`compose-up.sh`, `lib.sh`, `rehearsal-teardown.sh`) and phase 9 (`backup.sh`, `restore.sh`), workspace `docs/rules/git-workflow.md` (GIT-02: versions come from tags on `main`), `docs/rules/dependencies-and-licences.md`.
- Layout under `ARIADNEV_SRV_ROOT` (default `~/srv/ariadnev-feed`): `source` (clone of `bavanchun/ariadnev-feed-backend`), `releases/<tag>` (detached worktrees), `current` (symlink), `backups/`, `state/{deployed-tag,previous-tag,migration-applied,public-enabled,deploy.log}`.
- systemd 262 user manager with linger. User units cannot order themselves after the system `docker.service`, so `wait-docker.sh` polls the Docker socket.
- Entry condition: **O-15** (owner agreement to CORE-16 item C2) recorded; if not, deliver everything except the CI job and report `DONE_WITH_CONCERNS`.
- Safety rule (F5): no script, test or worker command runs `docker compose down`, `docker volume rm/prune` or `docker system prune` against project `ariadnev-feed`. Rehearsal runs in this phase use `ariadnev-feed-rehearsal` and `ARIADNEV_REHEARSAL_*`, then delete the rehearsal refs at the end (F4).

## Skills

`ak-cook`, `ak-worktree`, `ak-devops`, `ak-docs-seeker` (systemd user units: `Type=oneshot` with `Restart=on-failure`, `RemainAfterExit`, `systemctl --user link`; shellcheck release checksum), `ak-security`, `ak-vault`, `ak-test`, `ak-code-review`.

## Requirements

1. **`deploy/hp/deploy-release.sh <tag> [--check]`**:
   1. Refuse unless `<tag>` matches `^v[0-9]+\.[0-9]+\.[0-9]+$`. Run `git -C "$SRV/source" fetch --prune --tags origin`, require that the tag exists and that `git merge-base --is-ancestor <tag>^{commit} origin/main` succeeds. If `releases/<tag>` already exists, refuse if it is dirty or not at `<tag>^{commit}`; otherwise reuse it (so redeploying the current tag works cleanly).
   2. Run `preflight.sh`: Docker socket answers, >=5 GiB free on `$SRV`, `MemAvailable` >= threshold set from phase 7's recorded build peak (at least 1.5 GiB, F23), no concurrent deploy lock in `state/`, `/usr/bin/docker` hash matches recorded exec grants when `ak secrets grants --json` exposes them (otherwise warn that O-3 may be needed), and the notebook sleep checks pass (logind lid switch ignored, no idle sleep daemon active, `wlo1` Wi-Fi power save off, F22). With `--check`, stop here and print the planned steps.
   3. Export `ARIADNEV_DEPLOY_CONTEXT=release`. Create `releases/<tag>` detached worktree (if not reused) and build both images with `VERSION=<tag>` and `REVISION=<commit>`, tagged `ariadnev-feed-{api,ingestion}:<tag>`.
   4. Check whether volume `ariadnev-feed_pg-data` (or the `postgres` container) exists. If `pg-data` exists, run `backup.sh --project ariadnev-feed --reason pre-deploy`, verify a dump path was produced by this run, and **refuse to run migrations without a verified dump from this run** (F10). On a truly initial deploy where `pg-data` does not exist yet, record `initial deploy, no pg-data volume`.
   5. Determine whether pending migrations exist (or record `migration-applied=yes` when `migrate` applies one or more migrations, `no` otherwise) and write `state/migration-applied` together with the pre-deploy dump path (if any). Run `compose-up.sh --project production <tag> --ops migrate`. On failure before switching `current` on a first deploy (no `state/deployed-tag`), stop the stack (`docker compose -p ariadnev-feed stop`, never `down -v`), keep `pg-data`, and exit non-zero (F10).
   6. Switch `current` atomically (`ln -sfn` to a temporary name, then `mv -T`). Write `state/previous-tag` (only when `state/deployed-tag` exists and differs from `<tag>`) and `state/deployed-tag`, then run `install-units.sh`.
   7. Run `compose-up.sh --project production <tag>` from `current` (which passes `--profile public` only when `state/public-enabled` exists, F13), then `wait-healthy.sh ariadnev-feed 240`. Only when `state/public-enabled` exists, check `curl -fsS https://feed-api.ariadnev.com/v1/health` (three tries, 10 s apart).
   8. On failure after switching `current`: if `state/previous-tag` exists, run `rollback.sh` automatically and exit non-zero with the reason; if this is the first deploy (no previous tag), stop the stack (`docker compose -p ariadnev-feed stop`), keep the volume, and exit non-zero (F10).
   9. Keep the three newest releases and their images plus `previous-tag`. Remove older worktrees and release images only (never `down -v`, never `docker image prune -a` / `volume prune` / `system prune`), and run `docker builder prune --filter until=168h -f` to bound BuildKit cache growth (F21).
   10. Append one line per run to `state/deploy.log` (time, tag, commit, migration status, result). No secrets.
2. **`deploy/hp/rollback.sh [<tag>]`** (default: `state/previous-tag`):
   - Refuse with a clear message if no previous tag exists. Require `releases/<tag>` to exist and be clean at `<tag>`.
   - If `ariadnev-feed-api:<tag>` or `ariadnev-feed-ingestion:<tag>` is missing (for instance after a manual image prune), rebuild both images from `releases/<tag>` (F25).
   - Export `ARIADNEV_DEPLOY_CONTEXT=release`, switch `current`, run `compose-up.sh --project production <tag>` (respecting `state/public-enabled`, F13), run `wait-healthy.sh ariadnev-feed 240`, and swap `deployed-tag` / `previous-tag`.
   - Read `state/migration-applied` and print one of two explicit paths (F10):
     - if `no`: `"no migration applied: safe."`
     - if `yes`: `"migration applied: old release runs on the new schema only if the release notes say the migration is backward compatible; otherwise run deploy/hp/restore.sh <pre-deploy dump> --confirm-production-restore."`
3. **`deploy/hp/tunnel-on.sh` and `deploy/hp/tunnel-off.sh`** (F13):
   - The only commands that create or remove `state/public-enabled`.
   - `tunnel-on.sh`: require `state/deployed-tag` and `ARIADNEV_PROD_CLOUDFLARE_TUNNEL_TOKEN` metadata (`ref_exists`); create `state/public-enabled` (mode 0600), export `ARIADNEV_DEPLOY_CONTEXT=release`, run `compose-up.sh --project production "$(cat "$SRV/state/deployed-tag")"` so `cloudflared` starts under `--profile public` (attended, O-3 if prompted), and enable and start `ariadnev-feed-tunnel.service` if linked.
   - `tunnel-off.sh`: remove `state/public-enabled`, stop and disable `ariadnev-feed-tunnel.service` if linked (and run `docker compose -p ariadnev-feed stop cloudflared` if running). Never removes containers or volumes.
4. **`deploy/hp/preflight.sh`**, **`deploy/hp/wait-docker.sh <seconds>`** (polls `docker info`), and **`deploy/hp/install-units.sh`**:
   - `install-units.sh`: refuse if linger is off; `systemctl --user link` every unit file currently in `current/deploy/hp/systemd/`; `daemon-reload`; enable `ariadnev-feed.service` and any linked `.timer` units; **start `ariadnev-feed.service` (F16)**; enable and start `ariadnev-feed-tunnel.service` only if `state/public-enabled` exists, otherwise disable and stop it (F13). Idempotent.
5. **Units** in `deploy/hp/systemd/`:
   - `ariadnev-feed.service`: `Type=oneshot`, `RemainAfterExit=yes`, `ExecStartPre=%h/srv/ariadnev-feed/current/deploy/hp/wait-docker.sh 180`, `ExecStart=/usr/bin/docker compose -p ariadnev-feed start` (with no `-f` unless spike step 5 required the `-f` fallback), `ExecStartPost=%h/srv/ariadnev-feed/current/deploy/hp/wait-healthy.sh ariadnev-feed 240`, `ExecStop=/usr/bin/docker compose -p ariadnev-feed stop`, `Restart=on-failure`, `RestartSec=30`, `TimeoutStartSec=480`, `TimeoutStopSec=120`, `WantedBy=default.target`.
   - `ariadnev-feed-tunnel.service`: `Requires=ariadnev-feed.service`, `After=ariadnev-feed.service`, `ConditionPathExists=%h/srv/ariadnev-feed/state/public-enabled`, `ExecStart=/usr/bin/docker compose -p ariadnev-feed start cloudflared`, `ExecStop=/usr/bin/docker compose -p ariadnev-feed stop cloudflared` (or `--profile public` and `-f` if spike steps 5–6 required the fallback), same restart settings, `WantedBy=default.target`.
6. **Tests** (extending `deploy/hp/tests/run.sh`):
   - `--static` (CI-safe, no `ak`, no containers, no network, F12):
     - fixture git repository with an `origin` remote having `main`, `develop` and tags on each: `deploy-release.sh --check` accepts the `main` tag and refuses the `develop` tag, a non-semver tag, a missing tag and a dirty worktree;
     - temp `ARIADNEV_SRV_ROOT`: atomic `current` switch, `state/{deployed-tag,previous-tag,migration-applied,public-enabled}`, both `rollback.sh` messages (`migration-applied=yes` vs `no`), `tunnel-on.sh` / `tunnel-off.sh` state toggle, and safety grep confirming no `down`, `volume rm`, `volume prune` or `system prune` targets production;
     - `systemd-analyze --user verify` against a temporary `HOME` holding stub executables at every referenced `%h/srv/ariadnev-feed/current/...` path (F12).
   - `--host` (HP only):
     - live rehearsal check using `ariadnev-feed-rehearsal` and `ARIADNEV_REHEARSAL_*` (never `ariadnev-feed`, F5);
     - `preflight.sh` local checks (Docker socket, disk, memory, notebook sleep checks).
7. **CI job `deploy-scripts` (C2, needs owner agreement CORE-16, F12):** new job in backend `ci.yml` (`timeout-minutes: 15`, `permissions: contents: read`, checkout pinned by SHA). Downloads `shellcheck` `v0.11.0` (`shellcheck-v0.11.0.linux.x86_64.tar.xz`, published sha256 `8c3be12b05d5c177a04c29e3c78ce89ac86f1595681cab149b65b97c4e227198`; verified and recorded), runs `shellcheck` on `deploy/hp/**/*.sh`, and runs **`bash deploy/hp/tests/run.sh --static`** only. Add to `required.needs`. No job-level `if:` and no `continue-on-error`.
8. **README** section "Deploy" (one paragraph and a link to the runbook) and **runbook** sections "Update to a new tag", "Rollback" (explicitly stating the expand-then-contract backward-compatible migration expectation, F10/Q18), "Boot and supervision", and "Public kill switch" (`tunnel-on.sh`, `tunnel-off.sh`, `state/public-enabled`). Vietnamese copies.

## Files owned (backend)

`deploy/hp/{deploy-release,rollback,tunnel-on,tunnel-off,preflight,wait-docker,install-units}.sh`, `deploy/hp/systemd/{ariadnev-feed,ariadnev-feed-tunnel}.service`, `deploy/hp/tests/**`, `.github/workflows/ci.yml` (new `deploy-scripts` job and its `required.needs` entry only), README section "Deploy", runbook sections named above, and Vietnamese copies.

## Implementation steps

1. Worktree, branch `feature/release-scripts-and-units`. Check that O-15 (C2) is recorded. If not, deliver everything except the CI job and report `DONE_WITH_CONCERNS`.
2. Write the scripts, units and `--static` / `--host` tests. Run `run.sh --static` and `shellcheck`.
3. End-to-end on HP against the **rehearsal** project only (never `ariadnev-feed`, F5): build `dev-<short-sha>`, run `compose-up.sh --project rehearsal dev-<short-sha>` (the owner approves if asked, O-3, purpose `ariadnev-feed-rehearsal`), test `docker compose -p ariadnev-feed-rehearsal stop` and `start` with no `-f` and no `ak`, `wait-healthy.sh ariadnev-feed-rehearsal`, `docker kill` on `api` (Docker restarts it), and `run.sh --host`.
4. Clean up rehearsal and delete rehearsal secrets (F4): run `bash deploy/hp/rehearsal-teardown.sh`, remove `dev-<short-sha>` images, and delete every `ARIADNEV_REHEARSAL_*` ref with `ak secrets delete` and revoke their grants with `ak secrets revoke`. Do not leave any units linked or containers running.
5. CI job, `actionlint`, contract check, docs, validation, `ak-security`, `ak-code-review`, hand-off.

## Roles and hand-off

Worker never runs owner steps, never touches project `ariadnev-feed`, and never prints values. Leave changes uncommitted. HP-BE-Git opens the PR; the PR body quotes O-15 for the `ci.yml` change. End with the status block, validation output, step 3 rehearsal evidence (`docker ps` before and after, `run.sh --host` output) and rehearsal secret clean-up counts, changed files, and the PR body draft.

## Validation

```bash
cd backend
bash deploy/hp/tests/run.sh --static
bash deploy/hp/tests/run.sh --host
shellcheck deploy/hp/*.sh deploy/hp/tests/*.sh
actionlint .github/workflows/ci.yml
bash .policy/check-ci-contract.sh .github/workflows/ci.yml dotnet
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
systemctl --user list-unit-files 'ariadnev-*' --no-legend | wc -l                         # 0
docker ps -a --filter label=com.docker.compose.project=ariadnev-feed-rehearsal -q | wc -l # 0
docker ps -a --filter label=com.docker.compose.project=ariadnev-feed -q | wc -l           # 0
ak secrets list | grep -c ARIADNEV_REHEARSAL                                              # 0
```

## Risks

| Risk | Mitigation |
|---|---|
| `docker compose start` at boot races the Docker daemon | `wait-docker.sh`, `Restart=on-failure`; containers also come back through `restart: unless-stopped` |
| Automatic rollback after a migration the old release cannot read | Pre-deploy backup required whenever `pg-data` exists; `state/migration-applied` chooses the message; expand-then-contract in runbook (Q18) |
| Exec grants silently broken by a docker update | `preflight.sh` warns; deploys stop with exit 8 and the O-3 message; boot is not affected |
| Previous release images were pruned before a rollback | `rollback.sh` rebuilds missing images from `releases/<tag>` (F25) |

## Rollback

Revert the squash commit. On HP, step 4 already removed all rehearsal containers, volumes and `ARIADNEV_REHEARSAL_*` refs.
