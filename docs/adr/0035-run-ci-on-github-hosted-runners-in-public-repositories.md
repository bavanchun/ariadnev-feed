# 0035 Run CI on GitHub-hosted runners in public repositories

## Status

Accepted on 2026-12-13 under the project owner's agreement, given in the session on 2026-12-13 (Asia/Saigon):

- `"tôi nghĩ là cứ public đi để dùng runner free của github"`
- after being shown what the history of the four repositories would expose: `"Chấp nhận, public cả 4 repo"`

Supersedes [ADR 0033](0033-run-ci-on-self-hosted-runners.md). Amends [ADR 0002](0002-use-four-repositories.md), [ADR 0003](0003-use-gitflow-and-github-pro.md) and [ADR 0016](0016-use-opentofu-with-r2-state.md), which describe the repositories as private.

## Context

[ADR 0033](0033-run-ci-on-self-hosted-runners.md) moved CI for the four repositories (`ariadnev-feed`, `ariadnev-feed-backend`, `ariadnev-feed-frontend` and `ariadnev-feed-infra`) to self-hosted ephemeral runners on the ASUS host, because the hosted runner minutes of the personal account `bavanchun` were exhausted for private repositories.

The ASUS host was reinstalled on 2026-12-04. The reinstall removed the whole runner fleet: the `gh-runner` user, its rootless Docker daemon, the runner image and the dispatcher service. No runner is registered on any of the four repositories. Since then every CI job waits in the queue until GitHub cancels it, so no pull request can pass the `required` check and no change can merge.

GitHub-hosted runners are free for public repositories. Rebuilding the self-hosted fleet would restore CI but brings back the host coupling, the maintenance and the residual risks recorded in ADR 0033.

## Decision

- Make all four repositories public. The owner switched them to public on 2026-12-13. Rulesets on `main` and `develop` stay active, and workflow runs from fork pull requests by first-time contributors need approval before they start.
- Run every CI job on the GitHub-hosted image `ubuntu-24.04` (`runs-on: ubuntu-24.04`), named exactly rather than through the moving `ubuntu-latest` label. This covers the workspace reusable policy workflow (`.github/workflows/policy.yml`), the workspace `ci.yml` and the `ci.yml` of each child repository.
- Do not attach self-hosted runners to these repositories. A public repository runs workflows from pull requests that anyone can open, so a self-hosted runner would run untrusted code on the owner's machine.
- Keep the CI contract unchanged: the same job names, the `policy` and `required` structure, and every action pinned to a full commit SHA.
- The `infra/` OpenTofu configuration declares the repositories public, so a later apply does not turn them private again. Applying it stays an owner operation.
- The workspace conformance gate expects each repository to be public.

### Accepted exposure

Before agreeing, the owner was shown what the public history exposes, and accepted it:

- the owner's real name and personal email address in commit author metadata;
- hosting and security evidence documents, including tailnet addresses and the firewall layout of the host;
- plans, reports and journals kept in the workspace.

A gitleaks scan of the full history of all four repositories found no secrets on 2026-12-13.

## Consequences

- CI runs again on every pull request and push without depending on the ASUS host being on, awake and online.
- CI no longer uses the ASUS host, so the runner user, the rootless Docker daemon, the slot resource limits and the dispatcher are not rebuilt. The CI runner runbook and the pins of the runner image and its host binaries are retired with them.
- Jobs start on a clean GitHub image each time. Tools that a job downloads itself keep their checksum checks.
- The repository content and history are readable by anyone. Future commits must keep treating the repositories as public: no secrets, no personal data beyond the accepted author metadata, and no new host details beyond what the hosting documents already record.

## Residual risks

- **Hosted image drift:** `ubuntu-24.04` is a GitHub-maintained image that changes its preinstalled tools over time. A job that relies on a preinstalled tool can break without a change in the repository. Jobs that need an exact version install it with a pin and a checksum.
- **Self-review model in public:** [ADR 0003](0003-use-gitflow-and-github-pro.md) asks to revisit the shared identity and zero-approval review model when a repository becomes public. This decision does not change that model. Outside contributors cannot push to `main` or `develop`, their workflow runs need approval on the first contribution, and fork pull requests get a read-only token and no secrets. Changing the review model stays a separate owner decision.
- **Exposed host details:** the published hosting evidence describes the network layout of the ASUS host. The host does not rely on that information being secret; its protections are the firewall rules, the tunnel and the authentication they describe.

## Rejected alternatives

- **Rebuild the self-hosted fleet of ADR 0033:** keeps the repositories private at no cost, but brings back the host dependency and the maintenance, and leaves CI down until the rebuild is done.
- **Pay for hosted runner minutes on private repositories:** keeps the repositories private, but adds a recurring cost the owner chose not to take.
- **Use `ubuntu-latest`:** moves to a new Ubuntu release without a change in the repository, against the exact-pin rule.

## Sources

- [ADR 0033 Run CI on self-hosted ephemeral runners on ASUS](0033-run-ci-on-self-hosted-runners.md)
- [ADR 0034 Host AriadnevFeed on ASUS](0034-host-ariadnevfeed-on-asus.md)
- [Git workflow rules](../rules/git-workflow.md)
- [Security rules](../rules/security.md)
