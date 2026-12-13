# GitHub-hosted runners: implementation report

Date: 2026-12-13 (Asia/Saigon)

## Status

The first task (workspace) is complete. PR [bavanchun/ariadnev-feed#49](https://github.com/bavanchun/ariadnev-feed/pull/49) targets `develop`, and all four checks (`policy / policy`, `docs`, `scripts`, `required`) pass on GitHub-hosted `ubuntu-24.04` runners. The second task (child repos) is waiting for the controller to merge #49 and send the merge commit SHA.

## Workspace changes (branch `chore/github-hosted-runners`, commit `32849e4`)

- Workflows: every `runs-on: [self-hosted, ariadnev]` in `.github/workflows/ci.yml` and `policy.yml` is now `runs-on: ubuntu-24.04`. Job names, the `policy`/`required` structure and SHA pins are unchanged.
- Removed `.github/actionlint.yaml`. It only declared the `ariadnev` self-hosted label, so actionlint now reports any self-hosted label that is left over.
- `scripts/check-conformance.sh`: the Branches row now expects `.private == false`, and its message says "Keep the repo public". The test scripts don't cover this row, so no test changed. `check-ci-contract.sh` never checked `runs-on`, so it is unchanged.
- ADR 0035 `run-ci-on-github-hosted-runners-in-public-repositories`, in both English and Vietnamese. It supersedes ADR 0033 and amends ADR 0002, 0003 and 0016, because each of them describes the repositories as private. ADR 0033 is marked superseded and ADR 0034 now points to ADR 0035 for CI, in both languages.
- The CI runner runbook was removed in both languages, and the docs index now links ADR 0035. The "CI runner image and host binaries" pin table was removed from the dependency rules in both languages. The CI contract example in the git workflow rules now uses `ubuntu-24.04`.
- `policy/` is unchanged. `policy/sync.sh` regenerated the bundle with the same `POLICY_BUNDLE_SHA256` (`c89feeb5…`) and produced no diff.

## Checks

These passed locally: docs parity, check-docs, lefthook pre-commit, shellcheck, test-policy-hooks, test-conformance-rulesets, the CI contract check, and doctor. Conformance gave 43 PASS and exited 0; it ran from the worktree with `WORKSPACE_ROOT` set to the main checkout. actionlint is not installed locally, but it passed in CI.

## Deviation

The branch is named `chore/github-hosted-runners`. The pre-push branch-name hook rejects `ci/github-hosted-runners`, because the allowed prefixes are `feature/`, `bugfix/`, `chore/`, `docs/`, `release/` and `hotfix/`. The child repos will use the same name.

## Prepared for the child repos

`backend/`, `frontend/` and `infra/` are clean on `develop`. Each one has `self-hosted` in `.github/workflows/ci.yml` and in `.github/actionlint.yaml`. `frontend/README.md` also mentions it. The CHANGELOG mentions are history and will not change.

## Child repos (after the workspace merge `4cde6b9311011a902931fa7889402f33f458cb40`)

Each repo uses branch `chore/github-hosted-runners` and one commit. In every repo, all jobs now use `runs-on: ubuntu-24.04`, the shared `policy.yml` is pinned to the merge commit, and `.github/actionlint.yaml` (only self-hosted labels) is removed. The policy bundle hash did not change, so `.policy/` needs no re-sync. No README or AGENTS file in these repos mentions self-hosted runners; the one in the frontend README is about self-hosted fonts.

- **infra**, [#14](https://github.com/bavanchun/ariadnev-feed-infra/pull/14). CI is green: `policy`, `verify` and `required` pass. The repository module now sets `visibility = "public"`, and both tftest assertions expect public; the test run is renamed `every_repository_is_public`. README lines 3 and 9 are updated, as are the visibility mentions in the apply and import runbooks, in both languages. Locally, `tofu test` passed 9 of 9, and shellcheck, the review-plan tests and docs parity passed. No plan or apply was run.
- **frontend**, [#79](https://github.com/bavanchun/ariadnev-feed-frontend/pull/79). The dynamic `heavy`/`heavy-pr` label expression on `e2e` is now `ubuntu-24.04`. CI is green: `policy`, `verify`, `contract`, all five `e2e` shards, `licences` and `required` pass.
- **backend**, [#69](https://github.com/bavanchun/ariadnev-feed-backend/pull/69). CI is red only because of the known NuGet advisories. `build`, `integration`, `contract`, `licences` and `images` all fail at `dotnet restore --locked-mode` with NU1902/NU1903 errors. The packages are `Microsoft.Extensions.Identity.Core` and `Microsoft.AspNetCore.Identity.EntityFrameworkCore` 10.0.15, and `Microsoft.Bcl.Cryptography` 10.0.2. The `images` job fails at the same restore inside `docker build`. `policy` and `deploy-scripts` pass on hosted runners. The fix is backend PR #66; no package was changed here. After #66 merges, this branch needs to be updated from develop so CI runs again.

Status: DONE_WITH_CONCERNS. Workspace #49 is merged; infra #14 and frontend #79 are green; backend #69 waits on backend #66.
