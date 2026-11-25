---
phase: 9
title: "Phase 9: Backups and restore"
status: completed
priority: P1
effort: 0.75d
dependencies: [8]
repo: backend
branch: feature/postgres-backups
pr_title: "feat(deploy): back up postgres nightly and verify restores weekly"
---

# Phase 9: Backups and restore

## Overview

Self-hosting replaces a managed database, so this phase delivers what the provider would have done. It adds a verified dump script used nightly and before every migration, retention, a restore script for incidents, and a weekly automatic restore check into a throwaway container. Dumps stream through `docker exec` into user-owned files, which fixes the root-owned archive found in the smoke.

## Context

- Read: `plan.md`, `reports/runtime-spike.md` (step 7: local socket auth, dump ownership), phase 8's `deploy/hp/{compose.yaml,lib.sh,wait-healthy.sh}` and the runbook safety rules, the AppHost backup container in `src/AriadnevFeed.AppHost/Program.cs` (same verify-then-rename pattern), README "Run locally" (migrations are preceded by a verified backup).
- Backups live in `~/srv/ariadnev-feed/backups/` (mode 0700) on the same LUKS disk. An off-site copy is Q9, not this phase.

## Skills

`ak-cook`, `ak-worktree`, `ak-databases` (pg_dump custom format, pg_restore, roles), `ak-devops`, `ak-test`, `ak-code-review`.

## Requirements

1. **`deploy/hp/backup.sh --project NAME [--reason nightly|pre-deploy|pre-restore]`** (no default project; the production unit passes `ariadnev-feed`, tests pass `ariadnev-feed-test`). Backup never stops or removes anything. If the project's `postgres` container exists but is stopped, the script starts only that container, waits for it to be healthy, dumps, and stops it again (needed by deploys while the stack is stopped, F10). If the `<project>_pg-data` volume exists without a `postgres` container, fail loudly (do not skip a backup on an existing database volume). `set -euo pipefail`, `umask 077`. Check free space first (at least twice the last dump plus 1 GiB, otherwise exit 3 with a message). Run `docker exec <postgres container> pg_dump -U postgres -d platform --format=custom` into `backups/.platform-<UTC timestamp>-<reason>.dump.partial`. Verify with `docker exec -i <postgres container> pg_restore --list < file > /dev/null`, then rename to `platform-<timestamp>-<reason>.dump`. Write a `sha256sum` line beside it and print the final path. Resolve the container with `docker compose -p <project> ps -q postgres`. No secret is needed.
2. **Retention** in the same script after a successful nightly run: keep the 14 newest nightly dumps, plus the newest dump of each of the last 8 ISO weeks, plus the 5 newest pre-deploy dumps. Delete the rest and their checksum files. A dry-run flag prints what it would delete.
3. **`deploy/hp/verify-restore.sh [--project NAME]`**: take the newest dump, check its checksum and start a throwaway container from the same pinned pgvector image with `--network none`, `--memory 256m`, `POSTGRES_HOST_AUTH_METHOD=trust` and no volume. Restore with `pg_restore --no-owner -d platform`, then run the checks: the `__ef_migrations` tables of `platform`, `feed`, `identity` and `ingestion` each have at least one row, and the newest migration id in each equals the one in the live database when the live stack is running (otherwise it is printed); `feed.items`, `feed.sources` and `identity` user counts are printed as numbers. Remove the container (trap). Exit non-zero on any failure. Print counts only, never row content (OBS-02).
4. **`deploy/hp/restore.sh <dump> --confirm-production-restore`**: refuse without the flag. Run `backup.sh --reason pre-restore` first, stop `api` and `ingestion` (`docker compose stop`, no secrets), then `dropdb --force platform` and `createdb -O ariadnev_app platform` as `postgres`, `pg_restore --no-owner --role=ariadnev_app -d platform`, start `api` and `ingestion` (`docker compose start`) and run `wait-healthy.sh`. Print each step.
5. **systemd user units** (added in this phase, installed on HP in phase 13 by `install-units.sh`):
   - `deploy/hp/systemd/ariadnev-feed-backup.service` (oneshot, `ExecStart=%h/srv/ariadnev-feed/current/deploy/hp/backup.sh --project ariadnev-feed --reason nightly`) and `.timer` (`OnCalendar=*-*-* 03:30:00 Asia/Saigon`, `Persistent=true`, `RandomizedDelaySec=10min`).
   - `deploy/hp/systemd/ariadnev-feed-restore-check.service` (oneshot, runs `verify-restore.sh --project ariadnev-feed`, which only reads dumps and starts a throwaway container) and `.timer` (`OnCalendar=Sun *-*-* 04:30:00 Asia/Saigon`, `Persistent=true`).
   - Failures are visible with `systemctl --user --failed` and `journalctl --user -u <unit>`. The runbook gives both commands.
6. **Tests** in `deploy/hp/tests/`. Static part (`run.sh --static`, CI-safe): retention selection on empty files with fabricated names in a temporary directory, the refusal of `restore.sh` without its flag, and unit verification with `systemd-analyze --user verify` against a temporary home that holds stub executables at every referenced path (F12). Host part (`run.sh --host`, HP only, pulls the pinned image): a throwaway project `ariadnev-feed-test` (network subnet `172.30.230.0/24`) with only a `postgres` service and a generated in-memory password. Seed a small schema with an `__ef_migrations` table, run `backup.sh --project ariadnev-feed-test`, check that the file is owned by the user with mode 0600, run `verify-restore.sh`, run `restore.sh` on the test project and compare row counts, run retention with fabricated timestamps on empty files in a temporary directory (file names only), and refuse `restore.sh` without the flag. Tear everything down.
7. **Runbook** section "Backups and restore": where dumps are, retention, how to run a dump by hand, how to restore (exact commands), how to read the weekly check result, and that an off-site copy is not yet in place. Vietnamese copy.

## Files owned (backend)

`deploy/hp/{backup,verify-restore,restore}.sh`, `deploy/hp/systemd/ariadnev-feed-{backup,restore-check}.{service,timer}`, `deploy/hp/tests/**` (new backup tests and their lines in `run.sh`), runbook section "Backups and restore" in `docs/runbooks/hosting-on-hp.md` and the Vietnamese copy.

## Implementation steps

1. Worktree, branch `feature/postgres-backups`.
2. Write the scripts and units, then the tests. Run the tests (throwaway project only; no vault access needed).
3. `shellcheck` all scripts; the unit check runs inside `run.sh --static`.
4. Runbook section and translation, validation, `ak-code-review`, hand-off.

## Roles and hand-off

Worker leaves changes uncommitted and removes every test container and volume. HP-BE-Git opens the PR. End with the status block, validation output, changed files and the PR body draft.

## Validation

```bash
cd backend
bash deploy/hp/tests/run.sh --static
bash deploy/hp/tests/run.sh --host
shellcheck deploy/hp/*.sh deploy/hp/tests/*.sh
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
docker ps -a --filter label=com.docker.compose.project=ariadnev-feed-test -q | wc -l   # 0
```

## Risks

| Risk | Mitigation |
|---|---|
| A dump fails silently and old ones are pruned | Retention runs only after a verified dump; the weekly restore check fails loudly |
| Restore uses the wrong project and hits production during a test | Tests use `--project ariadnev-feed-test`; `restore.sh` requires the explicit flag and prints the project name first |
| Disk fills | Free-space check, retention, Docker `local` log driver caps |

## Rollback

Revert the squash commit. The timers are not installed on HP until phase 13. Test containers belong to `ariadnev-feed-test` only; never run a teardown on `ariadnev-feed`.
