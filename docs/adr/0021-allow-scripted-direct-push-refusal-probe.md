# 0021 Allow a scripted direct-push refusal probe

## Status

Accepted on 2026-11-23 by the project owner in the coordinator session.

## Context

The agent guard denies ad-hoc pushes to `main` and `develop`. The conformance gate needs to observe GitHub refusing a direct push to verify that branch protection works on the server.

## Decision

Agents may use the [push refusal probe](../../scripts/probe-push-refusal.sh) as the sole sanctioned way to verify GitHub's refusal of a direct push. The agent guard continues to deny ad-hoc pushes to `main` and `develop`. Run the probe manually against an authorized repository and keep live probe runs out of tests and CI.

## Consequences

The probe tries to push one empty commit to the selected branch. GitHub branch rulesets with no bypass actors enforce the pull-request requirement on the server. The probe reports failure loudly if GitHub accepts the push. If the applicable ruleset is missing, one empty commit can land on `develop`, or on `main` if explicitly selected. Revert that commit through a pull request.

## Rejected alternatives

- Allow ad-hoc direct-push probes. A reviewed script limits each attempt to a single branch and an empty commit.
- Rely on local refusal. A refusal before reaching GitHub leaves server-side enforcement unverified.

## Sources

- [GitFlow and GitHub Pro decision](0003-use-gitflow-and-github-pro.md)
- [Agent guard limits](../rules/agent-workflow.md#limit-of-the-agent-guard)
- [GitHub branch ruleset documentation](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/available-rules-for-rulesets#require-a-pull-request-before-merging)
