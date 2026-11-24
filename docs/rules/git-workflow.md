# Git workflow rules

Group GIT. Builds on CORE-02 (branch names), CORE-03 (commits) and CORE-04 (merges). Commit and pull request subjects are limited to 100 characters, measured after removing at most one trailing GitHub squash suffix (` (#<digits>)`) ([ADR 0030](../adr/0030-measure-the-commit-subject-limit-without-the-squash-suffix.md)). Merges into `main` follow GIT-04 ([ADR 0031](../adr/0031-name-the-git-agent-as-the-only-main-merger.md)).

| Code | Rule | Why | Enforced by |
|---|---|---|---|
| GIT-01 | Cut working branches (`feature/*`, `bugfix/*`, `chore/*`, `docs/*`) and `release/x.y.z` from `develop`; cut `hotfix/x.y.z` from `main`. Every branch ends by a pull request, never by a local merge into a shared branch. | One lifecycle for every repo keeps the history readable and the ruleset simple. | Repository ruleset on `main` and `develop`; branch-name check; review. |
| GIT-02 | Take the version number from the `release/x.y.z` or `hotfix/x.y.z` branch name. Tag `vX.Y.Z` on `main` after the release merge. No tool computes versions. | A name written by a person is the single source; a version calculator is one more thing to break. | Branch-name check; release checklist in the roadmap. |
| GIT-03 | Generate the changelog with git-cliff at release time from Conventional Commits. Do not edit it by hand. | A generated changelog cannot disagree with the history. | `cliff.toml` in each repo; review of the release pull request. |
| GIT-04 | An agent may merge its own pull request from a working branch into `develop` once CI is green. Only the git agent merges into `main`, and only a `release/x.y.z` or `hotfix/x.y.z` pull request whose description quotes the owner's agreement for that repository and version (CORE-05). No other agent merges into `main`. | Speed for routine work; the owner keeps the release gate through the quoted agreement, not through the merge click. | Agent guard (ask) on `gh pr merge` into `main`; ruleset requires the `required` check; review of the pull request description. |
| GIT-05 | Merge a dependency-update pull request only with the project owner's agreement. | An update changes what ships and what licence we carry (CORE-01). | Review; agent guard asks for merges into `main` only, so this one stays review-only. |
| GIT-06 | Change shared policy in this order: edit `policy/` (or `docs/rules/00-core.md`), run `policy/sync.sh .`, and update `POLICY_BUNDLE_SHA256` in `.github/workflows/policy.yml`, all in one workspace pull request. After it merges, each child repo opens one pull request that re-runs `sync.sh` from the merged SHA and bumps the pinned SHA in its `policy` job. | The hash constant and the bundle must move together or every pull request turns red. | Shared policy job (hash check); conformance gate compares each repo with its pinned SHA. |

## Branch lifecycle

```text
feature/* bugfix/* chore/* docs/*  --squash-->  develop
release/x.y.z                      --merge commit-->  main  --merge commit (back-merge)-->  develop
hotfix/x.y.z                       --merge commit-->  main  --merge commit (back-merge)-->  develop
```

`check-branch-name.sh <source> [<target>]` encodes the table: into `develop` the source is a working branch, `release/*`, `hotfix/*` or `main`; into `main` the source must be `release/x.y.z` or `hotfix/x.y.z`. With no target it only validates the name.

## CI contract

Every repo has `.github/workflows/ci.yml` that satisfies `check-ci-contract.sh <workflow file> <repo kind>`. The shared policy job runs it as `check-ci-contract.sh .github/workflows/ci.yml --repo <owner/name>` and reads the repo kind from `.policy/repos.txt` by the calling repository's name, so a caller cannot pick a weaker kind. The rules:

- Triggers: `pull_request` and `push`, both with `branches` containing `develop` and `main`, and no `paths` or `paths-ignore` filter on either trigger. A `types` list on `pull_request` includes `opened`, `synchronize` and `reopened` (and `ready_for_review` when draft pull-request gating is enabled). Workflows may define a top-level `concurrency` group per ref with `cancel-in-progress: true`.
- Jobs: every job that `.policy/ci-required-jobs.txt` lists for the repo kind (`dotnet`, `node`, `opentofu`, `workspace`) exists.
- Job `policy` uses `bavanchun/ariadnev-feed/.github/workflows/policy.yml@<40-character SHA>`. In the workspace repo it uses `./.github/workflows/policy.yml`, because workflow and bundle live in the same repo. The calling job grants `contents: read`. The shared workflow still accepts the `repo-kind` input from existing callers and ignores it.
- Job `required` has `if: always()` (or `if: always() && (github.event_name != 'pull_request' || github.event.pull_request.draft == false)` when draft pull-request gating is enabled), a `needs` list holding every other job in the file, and exactly one step with only `name`, `env` and `run` keys. The step runs `echo "$VAR" | jq -e 'all(. == "success")'` (or the same with `printf '%s\n' "$VAR"`), with `VAR` set to `${{ toJSON(needs.*.result) }}` and as the only entry in `env`, so it fails unless every result is `success`:

```yaml
required:
  if: always()
  needs: [policy, build]
  runs-on: [self-hosted, ariadnev]
  permissions: {}
  steps:
    - name: Every job succeeded
      env:
        RESULTS: ${{ toJSON(needs.*.result) }}
      run: echo "$RESULTS" | jq -e 'all(. == "success")'
```

- No job other than `required` has an `if:` at job level, except the canonical draft pull-request gate `if: github.event_name != 'pull_request' || github.event.pull_request.draft == false`.
- `continue-on-error` appears nowhere in the workflow, and neither the workflow nor the `required` job sets `defaults.run.shell`.

The ruleset requires the check `required`. Because the pull request itself defines its workflow, GitHub cannot stop a pull request that deletes the `policy` job; the contract check, the agent guard and the conformance gate detect it instead (accepted residual risk, recorded in the decision records).

## Policy bundle

`policy/` in the workspace is the source. `policy/sync.sh <target repo directory>` writes `<target>/.policy/` with exactly the files in the bundle table and nothing else, then writes two generated files:

- `CHECKSUMS`: one line `<sha256>  <path>` for each other file in `.policy/`, sorted with `LC_ALL=C`.
- `SOURCE`: `version=<policy/VERSION>` and `checksums_sha256=<sha256 of CHECKSUMS>`.

The bundle hash is the SHA-256 of `CHECKSUMS`. The shared policy job recomputes it from the actual files (it never trusts `CHECKSUMS`) and compares it with `POLICY_BUNDLE_SHA256`, a workflow-level `env` constant in `.github/workflows/policy.yml`. Editing `.policy/` and regenerating `CHECKSUMS` therefore still turns the job red.

`sync.sh` refuses to run while `policy/` or `docs/rules/` has uncommitted changes in the workspace.
