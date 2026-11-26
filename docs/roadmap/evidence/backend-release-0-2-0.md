# Backend Release `v0.2.0` Report

- **Date:** `2026-11-24` (+07)
- **Repository:** `bavanchun/ariadnev-feed-backend`
- **Release tag:** `v0.2.0` (annotated tag on `main`)
- **Related plan & evidence:** [plan.md](https://github.com/bavanchun/ariadnev-feed/blob/60b2eb2/plans/261123-1302-backend-first-slice-and-github-sign-in/plan.md), [phase-12-release-v0-2-0.md](https://github.com/bavanchun/ariadnev-feed/blob/60b2eb2/plans/261123-1302-backend-first-slice-and-github-sign-in/phase-12-release-v0-2-0.md), [slice-evidence.md](backend-first-slice-evidence.md)

## Release Artifacts & Post-Merge Verification (`Gate 3 B4`)

| Artifact / Check | Value / Evidence | Result |
|---|---|---|
| Pre-changelog cut commit on `develop` | `0df4f778de2b6e4d01aecda69284207d94d9252d` ([backend#32](https://github.com/bavanchun/ariadnev-feed-backend/pull/32); policy bundle `45fe938ee16e67a0625f848cc62f894dd27429163442852184008270f214dc5f` from workspace `947b87381490ea620bd745d8783751f0f1d468f8`) | Verified |
| Changelog commit on `release/0.2.0` | `37e52776ab7ca243b0148443ec7ba5ac18d5ed44` (`chore(release): generate the 0.2.0 changelog`, generated with `git-cliff 2.14.2`, unmodified) | Verified |
| Release PR (`release/0.2.0` -> `main`) | [backend#33](https://github.com/bavanchun/ariadnev-feed-backend/pull/33) (`chore(release): 0.2.0`); PR CI run `45275699699` PASS; merged via two-parent merge commit `0d9491c0dc20ca61781f9df1edfae88b61d7bb3a` (parents `d43aa17416dc1cacca0449c7b8d49a8b362b433f` and `37e52776ab7ca243b0148443ec7ba5ac18d5ed44`); `main` push run `45276451976` PASS | PASS |
| Annotated tag `v0.2.0` | `git cat-file -t v0.2.0` = `tag`; tag object `06ea8ecadf85590192de3c747221ab7d557f0f15`; `git rev-parse 'v0.2.0^{commit}'` = `0d9491c0dc20ca61781f9df1edfae88b61d7bb3a` == `origin/main` | PASS |
| Back-merge PR (`main` -> `develop`) | [backend#34](https://github.com/bavanchun/ariadnev-feed-backend/pull/34) (`chore(release): merge main back into develop`); PR CI run `45276522900` PASS; merged via two-parent merge commit `07009df8dc5dcecf46f29b04f3aa00adc02e1485`; post-merge `develop` run `45277481878` PASS; `git merge-base --is-ancestor origin/main origin/develop` exited `0` | PASS |

### Supporting Gate 3 Closure PRs

- [workspace#30](https://github.com/bavanchun/ariadnev-feed/pull/30) (`b698a3b`): Stage 1A exit evidence closure ([slice-evidence.md](backend-first-slice-evidence.md))
- [backend#31](https://github.com/bavanchun/ariadnev-feed-backend/pull/31) (`571ca29`): README sign-in guide and credential handling updates
- [workspace#31](https://github.com/bavanchun/ariadnev-feed/pull/31) (`947b873`): ADR 0030 commit-subject length measurement without trailing squash suffix and updated policy bundle
- [backend#32](https://github.com/bavanchun/ariadnev-feed-backend/pull/32) (`0df4f77`): Backend policy bundle re-sync (`45fe938ee16e67a0625f848cc62f894dd27429163442852184008270f214dc5f`)
- [infra#12](https://github.com/bavanchun/ariadnev-feed-infra/pull/12) (`f96f277`): Infra policy bundle re-sync

### Excluded Per `GIT-05` / `Gate 3 Q3`

- Renovate [backend#30](https://github.com/bavanchun/ariadnev-feed-backend/pull/30) (`chore(deps): update dependency dotnet-sdk to v10.0.404`) was intentionally excluded from `v0.2.0` and remains open for the owner.

## Pre-Cut Release Gate Summary

Executed on branch `release/0.2.0` at cut commit `0df4f778de2b6e4d01aecda69284207d94d9252d` (base `origin/main` `d43aa17416dc1cacca0449c7b8d49a8b362b433f`):

### Static, Build, Migrations, Contract, Policy & Security Checks

| Check | Command | Result |
|---|---|---|
| Restore | `dotnet restore AriadnevFeed.slnx --locked-mode` | PASS |
| Build | `dotnet build AriadnevFeed.slnx --no-restore -warnaserror` | PASS (`0` warnings, `0` errors) |
| Format | `dotnet format AriadnevFeed.slnx --no-restore --verify-no-changes` | PASS (clean) |
| Migrations | `DOTNET_EF=.local/ef/dotnet-ef bash tools/check-migrations.sh` (`dotnet-ef` `10.0.15`) | PASS (all 4 `DbContext`s clean: `PlatformDbContext`, `IngestionDbContext`, `IdentityDbContext`, `FeedDbContext`) |
| OpenAPI drift | `git diff --exit-code -- api/openapi/v1.json` | PASS (clean) |
| OpenAPI breaking | `oasdiff breaking` vs `origin/main` (`--fail-on ERR`) | PASS (`0` errors, `15` additions) |
| Package allowlist | `bash tools/check-packages.sh` | PASS (`217` packages) |
| Licences | `bash tools/check-licences.sh` | PASS (`224` packages) |
| Docs parity | `bash .policy/check-docs-parity.sh .` | PASS |
| Secret scan | `gitleaks git --config .policy/gitleaks.toml --redact --no-banner .` | PASS (`34` commits, `0` leaks) |
| Commit-message loop | `origin/main..HEAD` with `.policy/hooks/check-commit-msg.sh` | PASS (`16/16` commits passed, `0` rejected) |

### Full Test Suite (Executed Before AppHost)

- Command: `dotnet test --solution AriadnevFeed.slnx`
- **Total:** `246` passed, `0` failed, `0` skipped
  - `AriadnevFeed.Domain.Tests`: `21` passed
  - `AriadnevFeed.Application.Tests`: `35` passed
  - `AriadnevFeed.ArchitectureTests`: `15` passed
  - `AriadnevFeed.Api.ContractTests`: `53` passed
  - `AriadnevFeed.Api.IntegrationTests`: `52` passed
  - `AriadnevFeed.Ingestion.IntegrationTests`: `70` passed

### AppHost Stand-In + k6 Release Gate (`TEST-04`, `k6 v2.4.0`)

- `git diff origin/main -- load/smoke.js` verified zero threshold or load-profile changes (`vus: 10`, `duration: '20s'`; only added `GET /v1/feed/items?limit=20` checks).
- `k6 run load/smoke.js` **PASS** with thresholds as defined in `load/smoke.js`:
  - `checks`: `rate=100.00%` (`7608/7608`, threshold `rate==1`) — PASS
  - `http_req_failed`: `rate=0.00%` (`0/3804`, threshold `rate==0`) — PASS
  - `http_req_duration`: `p(95)=4.99ms`, `avg=2.12ms`, `max=35.35ms` (threshold `p(95)<100`) — PASS
  - Volume: `3804` HTTP requests across `1902` iterations
- Environment & teardown verification: ports `18080` and `18081` verified free before and after; zero leftover processes, Aspire containers, saved `Parameters:web-client-secret` keys, or dashboard run folders after the 20s async DCP teardown wait.

## Deviations from `phase-12-release-v0-2-0.md` (`Gate 3 B4`)

1. Installed pinned `dotnet-ef` `10.0.15` into `.local/ef` before running `tools/check-migrations.sh`.
2. Ran the full `dotnet test --solution AriadnevFeed.slnx` suite **before** starting AppHost, never concurrently.
3. Started AppHost with `/Users/vchun/Codes/My-projects/AriadnevFeed/backend/.local/aspire/aspire run --detach --non-interactive --nologo --apphost src/AriadnevFeed.AppHost/AriadnevFeed.AppHost.csproj -- --github-stand-in` and a throwaway `ARIADNEV_WEB_CLIENT_SECRET` (`openssl rand -hex 24`) in process environment only; checked ports `18080`/`18081` free before and after; verified zero saved `web-client-secret` keys; deleted only the single newly created `$HOME/.aspire/dashboard/runs/` folder after a 20s async DCP teardown wait.
4. Verified `git diff origin/main -- load/smoke.js` changed no threshold lines; ran `k6 run load/smoke.js` with unchanged thresholds.
5. Added `git diff --exit-code -- api/openapi/v1.json` and `oasdiff breaking` vs `origin/main` (`--fail-on ERR`).
6. Added `gitleaks git --config .policy/gitleaks.toml --redact --no-banner .` in place of clean-tree `lefthook run pre-commit`.
7. Added an explicit `origin/main..HEAD` commit-message replay loop (`16/16` passed) and post-merge two-parent merge commit, annotated-tag, and `origin/main` ancestor-of-`origin/develop` checks.

## Cross-Repo Conformance (`API-09` / `Gate 3 Q4`)

- `bash scripts/check-conformance.sh` passed all checks across `ariadnev-feed` (workspace) and `ariadnev-feed-infra`, and passed 11/12 checks across `ariadnev-feed-backend` and `ariadnev-feed-frontend`, with **only** `API-09` red (`Frontend OpenAPI bytes differ from backend origin/develop. Run frontend/scripts/api-sync.sh.`).
- Per `gate-3-decisions.md` Q4 (`API-09` puts backend first), `v0.2.0` was approved for release with `API-09` red.
- The `check-conformance.sh` green acceptance checkbox in [plan.md](https://github.com/bavanchun/ariadnev-feed/blob/60b2eb2/plans/261123-1302-backend-first-slice-and-github-sign-in/plan.md) remains OPEN (`- [ ]`) until the frontend repository runs `api:sync` and `check-conformance.sh` reports green.

## Recorded Gate 3 Follow-Ups

Non-blocking follow-ups recorded per `gate-3-decisions.md` (deferred to later backend/production phases; none blocked `v0.2.0`):

- **Minor 1 (`global.json` `rollForward`)**: Decide `global.json` `rollForward` policy.
- **Minor 2 (`FetchFailureKind.Unexpected`)**: Introduce a dedicated `FetchFailureKind` for unexpected errors.
- **Minor 3**: None.
- **Minor 4 (`HttpFeedFetcher` timeout filter)**: Align `HttpFeedFetcher` connect-timeout cancellation filter consistency.
- **Minor 5 (`AGENTS.md` EN+VI)**: Name `ModuleDbContextFactory<T>` in backend `AGENTS.md` and `docs/vi/_root/AGENTS.md`.
- **Minor 6 (Migration runbook)**: Note non-concurrent index rebuild behaviour for the Stage 9 first production migration runbook.
- **Minor 7**: None.
- **Minor 8**: Tracked under `Gate 3 Q4` (`API-09` red until frontend `api:sync`).
- **Minor 9 (Stage 9 production readiness)**: Configure forwarded headers for TLS proxy, dashboard persistence switch, and dedicated production GitHub OAuth App and web client secret.
- **Post-stage owner decision (`GIT-04` vs stage release protocol)**: Owner to decide after Stage 1 whether `GIT-04` ("an agent never merges into `main`") or the stage release protocol's pre-granted exception should be the canonical rule text.
