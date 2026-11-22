# 0016 Use OpenTofu with encrypted state on R2

## Status

Accepted on 2026-11-22.

## Context

Repository governance is managed as code. The stack needs shared state, concurrency protection and encryption for state and saved plans.

## Decision

Use OpenTofu with an S3-compatible Cloudflare R2 backend and `use_lockfile = true`. Encrypt state and saved plans client-side. The 2026-11-22 research verified OpenTofu 1.13.9 and the `integrations/github` provider 6.13.0. Pin the provider exactly and retain its lock file. Scope the R2 token to object access on the state bucket, and prefer a time-limited fine-grained GitHub token scoped to the four repositories.

## Consequences

Keep state and plans out of Git. OpenTofu and R2 each document the conditional write used for locking, but end-to-end contention on R2 is unverified. Record both commands and outcomes from the two-session test, including whether the second session is refused, whether the lock object appears and clears, and which GitHub token type the owner chose. Record token type and scope with no credential value.

## Rejected alternatives

- Terraform. Its BSL licence falls outside the adopted licence policy.
- Use per-machine local state. That leaves no shared coordination point for concurrent operators.

## Sources

- [Frontend and governance research](../../plans/reports/researcher-261122-2159-frontend-infra-governance.md)
- [Infrastructure and governance phase](../../plans/261122-1512-foundation-scaffold-and-governance/phase-05-infra-scaffold-and-github-governance.md)
- [ADR 0004](0004-apply-two-licence-tiers.md)
