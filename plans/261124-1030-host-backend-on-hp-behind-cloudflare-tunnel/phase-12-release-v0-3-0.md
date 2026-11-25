---
phase: 12
title: "Phase 12: Release v0.3.0"
status: completed
priority: P1
effort: 0.5d
dependencies: [4, 5, 6, "6a", 7, 8, 9, 10, 11]
repo: backend
branch: release/0.3.0
pr_title: "chore(release): 0.3.0"
---

# Phase 12: Release v0.3.0

## Overview

Cut backend `v0.3.0`, the first tag that can run on HP: it contains the production runtime configuration, the images, the compose stack, backups, release scripts and host audit. The flow is the same as `v0.1.0` and `v0.2.0`. Cut `release/0.3.0` from `develop`, generate the changelog with git-cliff, pass the release gate, merge into `main` with a merge commit after the owner agrees (O-12, CORE-05), tag `v0.3.0` on `main`, and merge `main` back into `develop` with a merge commit (CORE-04, GIT-02).

The order said "v0.2.0 first". `v0.2.0` cannot run behind the tunnel (no forwarded headers, loopback-only gRPC, no images), so the first production deploy uses `v0.3.0` (Q5). If the owner insists on a patch number, `release/0.2.1` is the same phase with a different name. A `hotfix/*` branch is not appropriate because these are features.

## Context

- Read: `AGENTS.md`, `.policy/core.md` (CORE-02, CORE-04, CORE-05), workspace `docs/rules/{git-workflow,testing}.md` (GIT-01 to GIT-04, TEST-04), `cliff.toml`, the `v0.2.0` release PR (#33) and back-merge (#34) as precedent.
- Entry conditions:
  - phases **4–11** merged into backend `develop`, CI green on `develop`;
  - phase **6a** (`api:sync` PR in `frontend`) merged into frontend `develop`, so the workspace conformance gate is green (F11);
  - owner has answered **Q5**.
- GIT-04 says an agent never merges into `main`. Unless the lead records a pre-granted owner agreement for this release as it did for `v0.2.0`, **the owner presses Merge on the release PR** after giving O-12. HP-BE-Git prepares everything else.
- Memory rule (F23): run no other worker and no concurrent image build while the release gate (`AppHost`, `k6`, `docker build`) runs.

## Skills

`ak-cook`, `ak-test`, `ak-web-testing` (k6), `ak-ship`, `ak-git`, `ak-github`, `ak-code-review`.

## Files owned

`CHANGELOG.md` on `release/0.3.0` (generated, GIT-03); the tag `v0.3.0`; this plan's `reports/release-0.3.0.md` (workspace).

## Implementation steps

1. **Gate (worker)** on a fresh worktree of backend `develop`: run the validation block (with no other worker or build running, F23). Everything is green, or stop and report.
2. **Branch and changelog (HP-BE-Git):** create `release/0.3.0` from `develop`, run `git cliff --tag v0.3.0 -o CHANGELOG.md`, commit `chore(release): generate the 0.3.0 changelog`.
3. **Release PR** `release/0.3.0` → `main` titled `chore(release): 0.3.0`. The body holds the gate evidence and the owner's agreement text (O-12) pasted verbatim. Merge with a merge commit after CI is green (the owner, or HP-BE-Git under a recorded pre-granted agreement).
4. **Tag** `v0.3.0` on the merge commit on `main` and push the tag.
5. **Back-merge PR** `main` → `develop` with a merge commit (never squash), CI green.
6. **Report** `reports/release-0.3.0.md`: commits, tag SHA, gate results and links to both PRs.

## Roles and hand-off

Worker runs only the gate and writes the report. HP-BE-Git does steps 2–5. End with the status block, the gate output and both PR links.

## Validation

```bash
cd backend
dotnet restore AriadnevFeed.slnx --locked-mode
dotnet build AriadnevFeed.slnx --no-restore -warnaserror
dotnet test --solution AriadnevFeed.slnx
git diff --exit-code -- api/openapi/v1.json
bash tools/check-packages.sh && bash tools/check-licences.sh
bash deploy/hp/tests/run.sh --static
bash deploy/hp/tests/run.sh --host
docker build --target api -t ariadnev-feed-api:gate . && docker build --target ingestion -t ariadnev-feed-ingestion:gate .
aspire run --apphost src/AriadnevFeed.AppHost/AriadnevFeed.AppHost.csproj -- --github-stand-in   # in a second visible pane, throwaway web secret as in the smoke; then here:
k6 run load/smoke.js                                                                              # TEST-04 (rate limits are off in Development)
aspire stop --apphost src/AriadnevFeed.AppHost/AriadnevFeed.AppHost.csproj                        # and clean ~/.aspire run folders as the README says
docker image rm ariadnev-feed-api:gate ariadnev-feed-ingestion:gate
cd .. && bash scripts/check-conformance.sh
```

## Risks

| Risk | Mitigation |
|---|---|
| The commit-subject check fails on a long squash subject in the range | ADR 0030 already strips one squash suffix; long subjects are caught on their PRs |
| A defect is found at the gate | Fix on `develop` through a `bugfix/*` PR and cut the release branch again; no product change on the release branch |
| Conformance gate fails because `frontend` has not synced OpenAPI `429` additions | Phase 6a is a hard entry condition (F11) |

## Rollback

Before the tag: close the PR and delete `release/0.3.0`. After the tag: never move a published tag; fix forward with `hotfix/0.3.1`.
