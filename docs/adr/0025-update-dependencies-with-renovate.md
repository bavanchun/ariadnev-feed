# 0025 Update dependencies with Renovate

## Status

Accepted on 2026-11-23 (approved by the project lead under the owner's delegated authority).

## Context

During Stage 0, dependency updates were performed by hand under DEP-05. Across four private repositories spanning .NET 10 LTS, pnpm/Node, OpenTofu and GitHub Actions, manual tracking does not scale and invites drift against exact-pin, licence, and GitFlow branch rules. Any update bot must produce lowercase kebab-case `chore/*` branches into `develop` (CORE-02), Conventional Commits without rule codes (CORE-03, CORE-08), exact version pins and full GitHub Actions commit SHAs (CORE-09, CORE-14), avoid denied packages (CORE-01, DEP-01), stay below .NET 11 (ADR 0005), respect pnpm's minimum release age in the frontend (ADR 0015), and never merge without the owner's agreement (GIT-05, CORE-16).

## Decision

Adopt the hosted Renovate GitHub App across the four private repositories (`ariadnev-feed`, `ariadnev-feed-backend`, `ariadnev-feed-infra`, `ariadnev-feed-frontend`). Renovate is licensed under AGPL-3.0-only and runs as an unmodified standalone service, which fits the standalone tier of CORE-01 and ADR 0004.

Encode the shared policy once in `renovate/default.json` in the workspace repository and extend it from each repository's `renovate.json` via `local>bavanchun/ariadnev-feed//renovate/default.json`, narrowing `enabledManagers` per repository (`github-actions` in workspace; `nuget` and `github-actions` in backend; `terraform` and `github-actions` in infra; `npm` and `github-actions` in frontend):

- **Branching and commits**: set `baseBranchPatterns` to `["develop"]`, `branchPrefix` to `"chore/"`, `additionalBranchPrefix` to `"renovate-"`, and `branchNameStrict` to `true` so generated branches match `chore/renovate-*` kebab-case. Use `:semanticCommits` with `chore(deps)` for dependencies and `ci(actions)` for GitHub Actions.
- **Pinning and release age**: set `rangeStrategy` to `"pin"`, extend `helpers:pinGitHubActionDigests`, and set `minimumReleaseAge` to `"3 days"` with `internalChecksFilter` `"strict"` (above pnpm's built-in 1-day default `minimumReleaseAge` of 1440 minutes in the frontend).
- **Deny list and .NET 10 cap**: disable every NuGet and npm entry from `.policy/packages-denied.txt` in `packageRules`, and cap .NET runtime-aligned NuGet packages (`Microsoft.AspNetCore.*`, `Microsoft.EntityFrameworkCore*`, `Microsoft.Extensions.*`, `System.*`, `dotnet-ef`, `Npgsql`, `Npgsql.*`) and the `dotnet-version` SDK datasource with `allowedVersions` `"<11.0.0"`. Moving to a newer .NET major requires a new ADR.
- **Grouping and cadence**: group Microsoft .NET 10, OpenTelemetry, Aspire, gRPC, Testcontainers, xUnit and Npgsql packages into one pull request per group; run weekly (`"before 6am on monday"`, `Asia/Ho_Chi_Minh`) with `prConcurrentLimit: 5`, `prHourlyLimit: 2`, and `lockFileMaintenance` disabled for this stage.
- **OpenTofu and NuGet lock files**: point `terraform-provider` and `terraform-module` lookups to `https://registry.opentofu.org` so Renovate updates `.terraform.lock.hcl` in-process, and disable `required_version` in the `terraform` manager so HashiCorp Terraform releases are never proposed against `.opentofu-version`. Disable Renovate updates for `bavanchun/ariadnev-feed` reusable workflow pins so policy bundle updates remain coordinated under GIT-06. For NuGet, Renovate refreshes `packages.lock.json` via `dotnet restore --force-evaluate`; if the hosted app cannot regenerate lock files for a pull request, CI's `--locked-mode` restore fails the check and the git agent regenerates the lock files on the Renovate branch before merge.
- **Owner review and manual boundaries**: keep `automerge` `false`. Every Renovate pull request requires the owner's agreement before merge (GIT-05). Pull requests touching `.github/workflows/**` receive the `needs-owner` label and the PR body note `"Workflow change: owner agreement required"` (CORE-16). Custom/regex managers and container image updates (`docker` datasource) stay disabled; container images and checksum-pinned CI tools remain manual under DEP-04.

## Consequences

- Each repository's `renovate.json` must merge to `develop` before the owner installs the Renovate GitHub App on that repository; otherwise Renovate opens an onboarding PR from `renovate/configure`, which CORE-02 rejects.
- Because the repositories are private, the Renovate GitHub App must be installed on the workspace repository as well as each child repository so `local>` preset resolution succeeds.
- Adding or removing entries in `.policy/packages-denied.txt` requires keeping the matching deny rule in `renovate/default.json` aligned, with CI's `licences` job remaining the authoritative gate.
- `renovate-config-validator --strict` is pinned to `renovate@44.257.9` for local validation under CORE-09.

## Rejected alternatives

- **GitHub Dependabot**: While GitHub's official Dependabot options support `pull-request-branch-name` customization (prefix, separator, case and template), dependency grouping, `cooldown`, OpenTofu, and GitHub Actions SHA updates, GitHub does not natively support cross-repository shared configuration presets (`extends`). Every repository would need to duplicate and keep in sync its own `.github/dependabot.yml` with the denied-package list, grouping rules and .NET 10 version caps.
- **Staying manual**: Continuing the Stage 0 manual process under DEP-05 adds ongoing toil across four repositories and increases the risk of falling behind on patch and security releases.

## Sources

- [ADR 0004 Apply two licence tiers](0004-apply-two-licence-tiers.md)
- [ADR 0005 Target .NET 10 LTS](0005-target-dotnet-10-lts.md)
- [ADR 0015 Use the frontend toolchain](0015-use-frontend-toolchain.md)
- [ADR 0016 Use OpenTofu with encrypted state on R2](0016-use-opentofu-with-r2-state.md)
- [Dependencies and licences rules](../rules/dependencies-and-licences.md)
- [Git workflow rules](../rules/git-workflow.md)
- [Delivery roadmap](../roadmap/roadmap.md)
- [Renovate configuration options](https://docs.renovatebot.com/configuration-options/)
- [Renovate shareable config presets](https://docs.renovatebot.com/config-presets/)
- [GitHub Dependabot configuration options](https://docs.github.com/en/code-security/dependabot/working-with-dependabot/dependabot-options-reference)
