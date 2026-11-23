---
phase: 9
title: "Phase 9: Renovate"
status: complete
priority: P2
effort: 1.25d
dependencies: []
group: A
repo: workspace, backend, infra
branch: chore/renovate (one per repo)
pr_title: "chore(deps): configure Renovate"
---

# Phase 9: Renovate

## Overview

Replace the manual update process of DEP-05 with Renovate, as the roadmap schedules for Stage 1A. A shared preset in the workspace repo encodes the project's rules once; each repo's `renovate.json` extends it. Renovate is enabled when the owner installs the Renovate GitHub App (owner-only prerequisite 2). The configuration merges first, and it must: a repo that has the app but no `renovate.json` on its default branch gets an onboarding PR from a `renovate/configure` branch, which the branch-name check rejects (CORE-02). This phase also writes ADR 0025, so the rule change and its decision record land together (DOC-03).

## Context

- Read: `AGENTS.md`, `.policy/core.md`, workspace `docs/rules/{dependencies-and-licences,git-workflow,enforcement-matrix}.md`, `policy/hooks/check-branch-name.sh`, `policy/hooks/check-commit-msg.sh`, `policy/packages-denied.txt`.
- Facts found during planning:
  - Branch names: `chore/*` with a kebab-case rest matching `[a-z0-9]+(-[a-z0-9]+)*`; no dots, slashes or capitals after the prefix (CORE-02). Renovate's default `renovate/` prefix and version dots would fail the `policy` job.
  - Commit and PR title: `type(scope)?: summary`, no rule codes, no `phase N` text (CORE-03, CORE-08). Renovate's semantic commits (`chore(deps): update dependency x to v1.2.3`) pass.
  - Exact pins everywhere (CORE-09), Actions pinned by full SHA (CORE-14), lock files restored in locked mode (DEP-02), PRs into `develop` only, squash merge (CORE-04).
  - Workflow edits need the owner's agreement (CORE-16); Renovate PRs that touch `.github/workflows/**` therefore wait for the owner's explicit approval in the PR.
  - A dependency-update PR is merged only with the owner's agreement (GIT-05). Renovate never merges by itself, and the git agent merges a Renovate PR only when that agreement is quoted in it.
  - The default branch of all four repos is `develop` (checked with `gh repo view` on 2026-11-23). Renovate reads a repo's configuration and a `local>` preset from the default branch, so files merged into `develop` take effect without a release.
  - `11.0.0` of the .NET runtime-aligned packages is on NuGet (seen 2026-11-23). ADR 0005 keeps the backend on .NET 10 LTS, so Renovate must not propose that major.
  - pnpm in the frontend refuses packages younger than its release-age gate; a Renovate PR for a release under that age would fail its install.
  - Downloaded CI binaries in `policy.yml` and `ci.yml` (gitleaks, actionlint, zizmor, yq, oasdiff) carry checksums Renovate cannot recompute; container images and CLI tools are also documented in licence tables (DEP-04). These stay manual.
- The frontend repo is out of scope for this plan; the frontend plan adds its own `renovate.json` extending the same preset in its phase 4, early, so the owner can install the app on all four repos in one go.

## Skills

`ak-cook`, `ak-worktree`, `ak-docs-seeker` (Renovate configuration options: `branchPrefix`, `branchNameStrict`, `baseBranchPatterns` or `baseBranches`, `rangeStrategy`, `helpers:pinGitHubActionDigests`, NuGet lock file support, OpenTofu/Terraform lock files, preset hosting from a private repo), `ak-github`, `ak-docs`, `ak-code-review`.

## Shared preset (workspace `renovate/default.json`)

Verify every option name against the current Renovate docs before writing it; options get renamed.

| Setting | Value | Why |
|---|---|---|
| `extends` | `config:recommended`, `:semanticCommits`, `helpers:pinGitHubActionDigests`, `:dependencyDashboard` | Baseline, Conventional Commits, SHA pins |
| `baseBranchPatterns` (the current name; `baseBranches` in older versions) | `["develop"]` | PRs never target `main`; explicit even though `develop` is the default branch |
| `branchPrefix` | `chore/` | CORE-02 prefix |
| `additionalBranchPrefix` | `renovate-` | Recognisable branches |
| `branchNameStrict` | `true` | Replaces dots and other characters with `-`; confirm lowercase output |
| `rangeStrategy` | `pin` | Exact versions (CORE-09) |
| `semanticCommitType` / `semanticCommitScope` | `chore` / `deps`; `ci` / `actions` for GitHub Actions | Passes the commit-msg check |
| `automerge` | `false` | Merges go through the git agent and CI (CORE-04) and need the owner's agreement (GIT-05) |
| `minimumReleaseAge` | `3 days`, with `internalChecksFilter` `strict` | No PR for a release the frontend's pnpm gate would refuse; also keeps very fresh releases out. Read the frontend's pnpm gate first and keep this value above it |
| `prConcurrentLimit`, `prHourlyLimit` | 5, 2 | Keeps review load sane |
| `packageRules` | disable every package on `.policy/packages-denied.txt` (NuGet and npm names, prefix entries as `matchPackagePrefixes` or patterns); group Microsoft `10.0.x` packages, OpenTelemetry, Aspire, Grpc, Testcontainers, xunit each into one PR; cap the .NET runtime-aligned packages (`Microsoft.AspNetCore.*`, `Microsoft.EntityFrameworkCore*`, `Microsoft.Extensions.*`, `System.*`, `dotnet-ef`, the `dotnet` SDK and the Npgsql EF Core provider) with `allowedVersions` below `11.0.0` (ADR 0005; a move to another .NET major needs its own ADR); label workflow updates `needs-owner` and add the PR body note "Workflow change: owner agreement required" | DEP-01, CORE-16 |
| `ignorePaths` / disabled managers | regex or custom managers off; no updates to checksum-pinned downloads or container image tags | Stay manual under DEP-04 |
| `lockFileMaintenance` | off for this stage | Avoid noise until the flow is proven |
| `schedule` | `["before 6am on monday"]`, `timezone` `Asia/Ho_Chi_Minh` | Weekly batch |

## Per-repo configuration

- Workspace `renovate.json`: `{"extends": ["local>bavanchun/ariadnev-feed//renovate/default.json"]}` (exact preset syntax verified); managers relevant to the workspace: GitHub Actions only.
- Backend `renovate.json`: extends the preset; NuGet with `packages.lock.json` regeneration (confirm in step 2 that the hosted app updates NuGet lock files; if it cannot, CI's `--locked-mode` restore fails the PR, and DEP-05 documents that the git agent regenerates the lock files on the Renovate branch); GitHub Actions.
- Infra `renovate.json`: extends the preset; OpenTofu providers and their lock file (confirm manager support for `.terraform.lock.hcl` under OpenTofu); GitHub Actions.

## Rule and docs updates (workspace)

- `docs/adr/0025-update-dependencies-with-renovate.md` (new, with its Vietnamese copy; section layout of ADR 0014): hosted Renovate app, shared preset, GitFlow-compatible branch names, pin strategy, the release-age setting, the .NET 10 cap, owner agreement on every merge (GIT-05) and on workflow updates (CORE-16), manual updates kept for images and checksum-pinned tools. Rejected: Dependabot (state only what `ak-docs-seeker` confirms about its branch naming and grouping), staying manual. Status "Accepted on <merge date>", approved by the project lead under the owner's delegated authority; quote that in the PR body.
- `docs/rules/dependencies-and-licences.md`: rewrite DEP-05 to: "Renovate proposes updates for NuGet, npm, GitHub Actions and OpenTofu providers from the shared preset, one group per pull request into `develop`; every Renovate PR passes the same checks and CORE-09 and is merged only with the owner's agreement (GIT-05); workflow updates need the owner's agreement (CORE-16); container images and checksum-pinned tools are updated by hand." The frontend plan's phase 2 edits the licence list paragraph of the same file; the git agent merges the two workspace PRs one at a time and the later one refreshes the Vietnamese `source_sha256`. Add Renovate (hosted app) to the non-package table with its licence (AGPL-3.0 for the Renovate project; the hosted app is a standalone service, so the standalone tier applies; verify).
- `docs/rules/enforcement-matrix.md`: DEP-05 row now names `renovate/default.json` and level detect/review.
- Vietnamese copies under `docs/vi/rules/` with refreshed `source_sha256`.

## Files owned

- Workspace: `renovate/default.json`, `renovate.json`, `docs/adr/0025-update-dependencies-with-renovate.md`, `docs/vi/adr/0025-update-dependencies-with-renovate.md`, `docs/rules/dependencies-and-licences.md`, `docs/rules/enforcement-matrix.md`, `docs/vi/rules/dependencies-and-licences.md`, `docs/vi/rules/enforcement-matrix.md`
- Backend: `renovate.json`
- Infra: `renovate.json`

Three PRs, one per repo, each on its own `chore/renovate` branch. Merge the workspace PR first (the preset must exist before the others resolve it).

## Implementation steps

1. Worktrees in the three repos; branches `chore/renovate`.
2. `ak-docs-seeker`: confirm option names, preset syntax for a private repo in the same installation, NuGet lock file handling, OpenTofu lock file handling, `branchNameStrict` output.
3. Write the preset and per-repo files (Renovate 44.257.9 was the newest on npm on 2026-11-23, AGPL-3.0-only, used here as an unmodified standalone tool). Validate each with the config validator of an exact Renovate version found in step 2: `npx --yes --package renovate@<exact version> renovate-config-validator --strict` (CORE-09).
4. Prove branch names: run `renovate --platform=local --dry-run=lookup` (pinned version, no token needed for local platform) in the backend worktree; feed every proposed branch name through `bash .policy/hooks/check-branch-name.sh <name> develop` and every proposed commit message through `bash .policy/hooks/check-commit-msg.sh "<message>"`. All must pass. Also confirm in the dry-run output that no .NET `11.x` update and no update to a denied package is proposed. Record the list in the PR body.
5. Write ADR 0025; update the rules and translations; `check-docs-parity.sh`, `check-docs.sh`.
6. `ak-code-review`; hand over three uncommitted change sets.
7. This phase is done when the three PRs are merged and step 4 passed. Tell the orchestrator that the owner can now install the app on the workspace, backend and infra repos (and on the frontend repo once its `renovate.json` is on `develop`). If the app is already installed: confirm the dependency dashboard issue appears in each repo, that no `renovate/configure` onboarding PR exists, and that the first PR targets `develop`, uses a `chore/renovate-...` branch and passes the `policy` job; record the links. If it is not installed, report "configured, awaiting install"; phase 10 repeats the check. Never wait for the install.

## Roles and hand-off

- Worker: started by the Gemini orchestrator (`agy`). Read `plan.md` sections "Execution roles" and "Coordination rules" first. Leave every change uncommitted on `chore/renovate` in each of the three repos; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens one PR per repo titled `chore(deps): configure Renovate` into `develop` (workspace first), waits for CI and squash-merges.
- End with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the list of changed files and the PR body draft.

## Validation

```bash
# workspace worktree
npx --yes --package renovate@<pinned> renovate-config-validator --strict renovate.json renovate/default.json
bash .policy/check-docs-parity.sh .
bash scripts/check-docs.sh
lefthook run pre-commit
# backend and infra worktrees
npx --yes --package renovate@<pinned> renovate-config-validator --strict renovate.json
bash .policy/hooks/check-branch-name.sh chore/renovate-example-name develop   # repeat for every dry-run branch
# after install
gh pr list -R bavanchun/ariadnev-feed-backend --author 'app/renovate' --json number,headRefName,baseRefName
gh pr checks <number> -R bavanchun/ariadnev-feed-backend
```

Done (CORE-12): three PRs green; ADR 0025 and the rule docs in both languages; enablement confirmed or explicitly pending the owner's install.

## Risks

| Risk | Mitigation |
|---|---|
| `branchNameStrict` output still violates kebab-case (for example consecutive dashes) | Dry-run check in step 4; adjust `branchTopic` templates until every name passes |
| Renovate cannot regenerate NuGet lock files on the hosted app | CI `--locked-mode` fails the PR; the git agent regenerates locks on the Renovate branch; documented in DEP-05 |
| Preset in a private repo not readable by the app | Owner installs the app on the workspace repo too (owner-only prerequisite 2) |
| The app is installed on a repo before its `renovate.json` is on `develop` | Renovate opens an onboarding PR from `renovate/configure`, which fails the branch-name check; close that PR, merge the configuration, and let Renovate re-run. The orchestrator tells the owner when each repo is ready |
| A denied package proposed through a transitive pin | Deny rules in the preset plus the CI package check |

## Rollback

Delete `renovate.json` from a repo (one PR) or uninstall the app. DEP-05's manual process text is restored by reverting the docs PR.
