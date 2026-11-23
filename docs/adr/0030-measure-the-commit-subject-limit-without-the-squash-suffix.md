# 0030 Measure the commit subject limit without the squash suffix

## Status

Accepted on 2026-11-24, approved by Vchun-Lead (deputy project lead) under the owner's delegated stage authority (deputy lead rule of 2026-11-24 03:33). Treated as a CORE-13 exception: it amends commit subject length measurement under CORE-03 and CORE-13 without editing `docs/rules/00-core.md`.

Decision line: "Approved by Vchun-Lead under the owner's delegated stage authority (deputy lead rule, 2026-11-24 03:33): measure the 100-character commit subject limit without a single trailing GitHub squash suffix."

## Context

The shared pull request title check accepts Conventional Commits titles up to 100 characters. When a working branch enters `develop` by squash merge (ADR 0003, CORE-04), GitHub appends ` (#<digits>)` to the title to form the commit subject. When a release pull request later merges `develop` into `main`, the shared policy workflow checks every commit in the release range with `check-commit-msg.sh`, rejecting commits on `develop` whose history cannot be rewritten.

Two backend commits on `develop` hit this contradiction: `ba9b3e7` (103 characters, pull request `#28`) and `5718765` (102 characters, pull request `#17`). Both passed the pull request title check and fail the commit-message check on subject length only. Because subjects that previously failed the check will now pass, this change is recorded as a CORE-13 exception.

## Decision

Keep the commit and pull request subject limit at 100 characters. In `policy/hooks/check-commit-msg.sh`, strip at most one trailing ` (#<digits>)` suffix right before the length check only. Add no new CLI flag; commit messages and pull request titles share one behaviour.

Everything else in the hook stays forbidden and unchanged: Conventional Commits format, English text, no AI attribution or robot marker, no rule codes, no phase numbers, and the 100-character limit itself (including any ` (#<digits>)` in the middle of a subject or a second trailing suffix) all still run against the full message.

## Consequences

Both the pull request title check and the commit-message check enforce the same 100-character limit on the text the author wrote. `scripts/test-policy-hooks.sh` guards the 100/101-character boundary, single trailing suffix removal, mid-subject suffix rejection, and double trailing suffix rejection. Under GIT-06, the workspace regenerates `.policy/` with `policy/sync.sh .` and updates `POLICY_BUNDLE_SHA256` in `.github/workflows/policy.yml`, and each child repo re-syncs `.policy/` and bumps its pinned `policy` workflow SHA.

## Rejected alternatives

- Lifting the `required` check on `main` or adding a bypass actor. Refused: it disables the release gate for the entire release, violating CORE-13.
- Rewriting merged `develop` history or excluding commits from the release range. Impossible under branch protection and GitFlow; a revert commit does not remove an earlier commit subject from history.

## Sources

- [ADR 0003 Use GitFlow and GitHub Pro with a shared account](0003-use-gitflow-and-github-pro.md)
- [ADR 0018 Distribute shared policy](0018-distribute-shared-policy.md)
- [ADR 0028 Allow 0BSD for runtime packages](0028-allow-0bsd-for-runtime-packages.md)
- [Core rules](../rules/00-core.md)
- [Git workflow rules](../rules/git-workflow.md)
