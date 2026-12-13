# 0003 Use GitFlow and GitHub Pro with a shared account

## Status

Accepted on 2026-11-22.

Amended by [ADR 0031](0031-name-the-git-agent-as-the-only-main-merger.md) on 2026-11-24: only the git agent merges into `main`, quoting the owner's agreement for that repository and version.

Amended by [ADR 0035](0035-run-ci-on-github-hosted-runners-in-public-repositories.md) on 2026-12-13: the four repositories are public and CI runs on GitHub-hosted runners. The shared identity and zero-approval review model are unchanged.

## Context

The project uses private repositories under one owner identity. GitHub Pro supports branch rulesets for them. The owner and agents share `bavanchun`, and a pull request author cannot approve their own pull request.

## Decision

Use GitFlow with `develop` as the default branch and `main` for releases and hotfixes. Agents may squash-merge work into `develop` after CI passes. Every merge into `main` requires explicit approval from the owner. Use merge commits for release and hotfix merges into `main` and for merging `main` back into `develop`. Configure zero required approvals and require the `required` status check once enforcement is enabled.

## Consequences

The owner accepts that CI runs a workflow defined by the pull request itself. With zero required approvals, GitHub cannot prevent a pull request from weakening its own CI, including removing `policy` while preserving a passing `required` check. Mitigations are the CI contract checked by `policy`, the pinned policy bundle hash, the agent hook and the conformance gate at each milestone. The agent hook applies only to Claude Code. Revisit the identity and review model when a repository becomes public or a second person joins.

## Rejected alternatives

- GitHub Free for the private repositories. The server-side protections needed for GitFlow would be unavailable.
- A separate agent account or bot with required independent approval. The owner chose a shared identity for solo development.

## Sources

- [Foundation plan](../../plans/261122-1512-foundation-scaffold-and-governance/plan.md)
- [Frontend and governance research](../../plans/reports/researcher-261122-2159-frontend-infra-governance.md)
- [Infrastructure and governance phase](../../plans/261122-1512-foundation-scaffold-and-governance/phase-05-infra-scaffold-and-github-governance.md)
- [Conformance and milestone phase](../../plans/261122-1512-foundation-scaffold-and-governance/phase-07-conformance-gate-and-milestone-review.md)
