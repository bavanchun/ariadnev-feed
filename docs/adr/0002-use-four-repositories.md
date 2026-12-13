# 0002 Use four repositories

## Status

Accepted on 2026-11-22.

Amended by [ADR 0035](0035-run-ci-on-github-hosted-runners-in-public-repositories.md) on 2026-12-13: the four repositories are public.

## Context

The project needs a home for shared governance and separate delivery histories for the backend, web and infrastructure.

## Decision

Keep four private repositories. The workspace owns shared documentation, policy and orchestration. The three child repositories are checked out independently at `backend/`, `frontend/` and `infra/`. The workspace ignores those paths in `.gitignore`.

## Consequences

Each child repository can build and ship on its own. A change that crosses the API boundary needs coordinated pull requests and a versioned OpenAPI contract. See [the architecture overview](../architecture/overview.md#api-contract-changes).

## Rejected alternatives

- Monorepo. It would make cross-stack changes atomic, at the cost of coupling the three delivery histories and their CI.
- Git submodules. Their recorded commits would add workspace pointer updates to independent releases.

## Sources

- [Foundation brainstorm contract](../../plans/reports/brainstorm-261122-1931-ariadnevfeed-foundation.md)
- [Foundation plan](../../plans/261122-1512-foundation-scaffold-and-governance/plan.md)
- [Workspace ignore rules](../../.gitignore)
