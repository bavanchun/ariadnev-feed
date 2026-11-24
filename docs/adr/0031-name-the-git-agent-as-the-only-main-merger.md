# 0031 Name the git agent as the only merger into main

## Status

Accepted on 2026-11-24 by the project owner. Amends [ADR 0003](0003-use-gitflow-and-github-pro.md).

Decision line: "Owner agreement 2026-11-24 10:15: amend GIT-04 as recommended (owner answered '3 ok')."

## Context

The old GIT-04 sentence "An agent never merges into `main`" is stricter than CORE-05 and ADR 0003, which require only the owner's explicit agreement for each merge into `main`. It cannot be enforced. The owner and the agents share the `bavanchun` account (ADR 0003), the `main` ruleset has no bypass actor and cannot tell who clicked merge, and the agent guard runs only in Claude Code while the git agent is Codex. In practice the git agent ran the backend 0.2.0 release (merge commit, annotated tag, back-merge) under a stage-wide delegation. A rule that practice does not follow weakens the rest.

## Decision

Replace the sentence with: only the git agent merges into `main`, and only a `release/x.y.z` or `hotfix/x.y.z` pull request whose description quotes the owner's agreement for that repository and version (CORE-05). No other agent merges into `main`. Merging into `develop` is unchanged.

The owner's agreement must name the repository and the version, for example "agree to release frontend 0.2.0 into main". It may be given in advance, but never as a stage-wide blanket. The git agent copies it into the release or hotfix pull request description.

## Consequences

Each future release needs its own per-repository, per-version owner line. The release gate is the quoted agreement plus review of the pull request description, and the `required` check stays. No hook, ruleset or workflow changes. The policy bundle does not change: GIT-04 lives in `docs/rules/git-workflow.md`, and `policy/sync.sh` copies only `docs/rules/00-core.md` into `.policy/`.

## Rejected alternatives

- Keeping the old sentence and doing releases by hand. It causes more merge-method mistakes and is still unenforceable.
- A separate bot account with required approval. ADR 0003 already rejected it.
- Keeping the stage-wide blanket delegation as the default. It conflicts with CORE-05, which asks for the agreement in the working session.

## Sources

- [ADR 0003 Use GitFlow and GitHub Pro with a shared account](0003-use-gitflow-and-github-pro.md)
- [Core rules](../rules/00-core.md) (CORE-05)
- [Git workflow rules](../rules/git-workflow.md)
