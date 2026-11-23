---
title: Foundation conformance gate and v0.1.0 release
date: 2026-11-23
summary: "Gate run twice around a repair round, enforce_checks applied in four repos, v0.1.0 tagged and merged back in all four"
---

# Foundation conformance gate and v0.1.0 release

# Foundation conformance gate and v0.1.0 release

## What happened

- Ran the ten gate checks and 17 rule-breaking probes on fresh clones. First run: all checks green, 16 of 17 probes as expected. A reviewer found 2 High and 6 Medium defects, so the owner declined the milestone and ordered repairs.
- Repairs landed (policy bundle, conformance script, `review-plan.sh`, SPDX check, licence pair). Re-verified on fresh clones: all checks green, all 17 probes as expected. Backend outbox, inbox and health findings stayed as accepted follow-ups.
- `enforce_checks` was applied one repository at a time with saved encrypted plans, each 0 to add, 2 to change, 0 to destroy. The final full plan reports no changes.
- The owner approved the milestone and agreed to the four merges. Each repository got `release/0.1.0`, a generated changelog and a merge commit into `main`, then tag `v0.1.0` and a merge-back pull request. `main` is an ancestor of `develop` in all four.

## Findings worth keeping

- The first frontend release pull request failed Biome: the git-cliff template swallowed newlines, and nothing had ever run the generated changelog through the repository checks. Run the changelog generator and the format check in the repository once before the first release.
- A new check is only trusted after it is shown to fail: the always-green `required` step and a Merge-titled pull request were both missed until a probe tried them.
- Probes that need an edit the agent guard denies (policy bundle, existing workflow, direct push) need an owner-approved route written down before the gate starts.
- `DOTNET_SYSTEM_NET_DISABLEIPV6=1` makes the Aspire AppHost time out; set it only for `dotnet restore` when that stalls.

## Follow-ups after v0.1.0

- Backend: inbox dead-letter queue, outbox, health findings (backend#8, #9, #10), timeouts in CI (backend#12).
- Workspace: guard gaps, merge-commit check at pull request time, pre-push ref name, conformance matcher check, policy tests in CI (workspace#16 to #20, the last needs the owner's agreement).

> Historical work record — not durable authority. Prefer docs/specs/ADRs for current decisions.
