# 0016 Use OpenTofu with encrypted state on R2

## Status

Accepted on 2026-11-22.

Amended by [ADR 0035](0035-run-ci-on-github-hosted-runners-in-public-repositories.md) on 2026-12-13: the configuration declares the four repositories public.

## Context

Repository governance is managed as code. The stack needs shared state, concurrency protection and encryption for state and saved plans.

## Decision

Use OpenTofu with an S3-compatible Cloudflare R2 backend and `use_lockfile = true`. Encrypt state and saved plans client-side. The 2026-11-22 research verified OpenTofu 1.13.9 and the `integrations/github` provider 6.13.0. Pin the provider exactly and retain its lock file. Scope the R2 token to object access on the state bucket, and prefer a time-limited fine-grained GitHub token scoped to the four repositories.

## Consequences

Keep state and plans out of Git. The infrastructure scaffold verified R2 lock contention on 2026-11-22. One session held the lock at the `tofu apply` confirmation prompt. A second session ran `tofu plan -lock-timeout=0` and received `412 PreconditionFailed` from R2 with details of the lock holder. The first session then cancelled the apply without making changes.

The expected lock key for `use_lockfile` is `github/terraform.tfstate.tflock`. A bucket listing after the applies returned only `github/terraform.tfstate`. The listing establishes that no lock object remained after the operations. The held-lock observation came from OpenTofu's contention response. The fetched state object contained an `encrypted_data` field and no plaintext resource names.

The configuration was applied one repository at a time with the owner's approval for each apply. All four repositories are private, default to `develop` and have active rulesets on `main` and `develop`. GitHub accepted the rulesets on the private repositories. The owner verified that GitHub rejects a direct push to `develop` with `GH013` and requires a pull request.

The owner accepted these access and enforcement choices for the foundation.

| Item | Accepted choice |
|---|---|
| GitHub personal access token | The fine-grained token covers all repositories in the account for reuse in later automation, beyond the four repositories managed by this stack. It expires on 2027-11-23. |
| R2 token | Read and write access to objects in the state bucket only. It expires on 2027-11-22. |
| Vault exec grants | Grants for `tofu` have no expiry and are tied to the binary path. A new binary path requires new grants. |
| Ruleset bypass | The bypass lists are empty. The pull request requirement applies to the owner as well. |

## Rejected alternatives

- Terraform. Its BSL licence falls outside the adopted licence policy.
- Use per-machine local state. That leaves no shared coordination point for concurrent operators.

## Sources

- [Frontend and governance research](../../plans/reports/researcher-261122-2159-frontend-infra-governance.md)
- [Infrastructure and governance phase](../../plans/261122-1512-foundation-scaffold-and-governance/phase-05-infra-scaffold-and-github-governance.md)
- [Infrastructure scaffold PR and verification](https://github.com/bavanchun/ariadnev-feed-infra/pull/1)
- [ADR 0004](0004-apply-two-licence-tiers.md)
