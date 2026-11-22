# 0018 Distribute one shared policy bundle

## Status

Accepted on 2026-11-22.

## Context

Four repositories need a common enforcement contract and must be able to reproduce the policy that a particular CI run used.

## Decision

Keep the source in workspace `policy/` and generate `.policy/` in all four repositories with `policy/sync.sh`. Pin the expected bundle hash in the shared workflow so regenerated local checksums alone cannot attest to the bundle. The CI contract pairs a `policy` job using the shared workflow with a `required` job that aggregates all other jobs. Child repositories pin the shared workflow by commit SHA. The workspace uses a local call.

## Consequences

Change source policy, regenerate the workspace bundle and update the expected bundle hash together in one workspace pull request. After it merges, each child updates its bundle and workflow SHA together in its own pull request. The workflow integrity limit is documented in [ADR 0003](0003-use-gitflow-and-github-pro.md).

## Rejected alternatives

- Maintain separate rule copies. Small changes can drift across repositories.
- Trust each receiving repository's checksums alone. That provides no independent reference when its copy changes.
- Reference a moving shared branch. Past CI runs would be harder to reproduce.

## Sources

- [Foundation plan](../../plans/261122-1512-foundation-scaffold-and-governance/plan.md)
- [Workspace rulebook phase](../../plans/261122-1512-foundation-scaffold-and-governance/phase-01-workspace-rulebook.md)
- [Conformance and milestone phase](../../plans/261122-1512-foundation-scaffold-and-governance/phase-07-conformance-gate-and-milestone-review.md)
