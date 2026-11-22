# Code review: foundation scaffold (main..develop, four repos)

Date: 2026-11-23. Read-only review for the conformance gate.
Clones reviewed (develop heads): workspace `af9a7c8`, backend `3cdd763`, frontend `38d2b7d`, infra `18a982c`.
Policy hooks are byte-identical between the workspace head and pin `6f51136` (only `licences-allowed.txt`
and the bundle hash differ), so every hook finding applies to every repo.
Paths below are relative to each repo root. Known and accepted items from the brief are not repeated.

Evidence method: every finding marked "reproduced" was run against the clone's own script with a
scratch input (no repo file was changed). `shellcheck` on all reviewed shell sources: clean.

## Summary

| Severity | Count |
|---|---|
| Critical | 0 |
| High | 2 |
| Medium | 6 |
| Low | 5 |

---

## High

### H1. `review-plan.sh` truncates nested diffs, so a weakened ruleset reads as "no visible change" (reproduced)

- Repo: infra. File: `tools/review-plan.sh:79` (`show()` cuts every value to 117 chars) and `:86-95` (attributes listed only for `update`).
- What goes wrong: `github_repository_ruleset.rules` is one nested list. Its JSON is far longer than
  120 characters, and the first 117 characters (`creation`, `deletion`, `non_fast_forward`, start of
  `pull_request`) are the same before and after almost any change. A plan that drops
  `required_status_checks`, changes `allowed_merge_methods`, or removes `pull_request` prints two
  identical truncated strings, then `plan accepted`, exit 0.
- Failure scenario: a PR sets `enforce_checks = false` (or edits the module). The owner runs the
  documented `tofu show -json | tools/review-plan.sh` before the guard's `tofu apply` ask. Output:
  `rules: [{"creation":false,...,"pull_request":[{"required_approving_review... -> [{"creation":false,...` and `plan accepted`. The owner approves an apply that removes the required check from `main` and `develop`.
  Reproduced with a fixture whose only change is `required_status_checks: [...] -> []`: exit 0, no visible difference.
- Also: `create` actions print only the address, so a new ruleset or permission resource is accepted with no attribute shown.
- Fix: print nested diffs as full paths (e.g. `jq 'paths(scalars)'` over before/after, emitting `rules[0].required_status_checks[0].required_check[0].context: "required" -> (absent)`), never truncate inside the review output, and print `after` attributes for `create`. Better still, refuse plans that remove `required_status_checks`/`pull_request`, lower `enforcement`, add `bypass_actors`, or set `sha_pinning_required=false`. Add a fixture for each to `tools/tests/`.

### H2. The inbox dead-letters a delivery on the first transient failure, so events are lost, not retried

- Repo: backend. File: `src/AriadnevFeed.Infrastructure/Platform/InboxConsumer.cs:88-92` (`BasicNackAsync(..., requeue: false)` for every exception), `BrokerQueues.cs:14-19` (DLX to `platform.events.dead`).
- What goes wrong: any exception in the handler path (Postgres failover, a lock timeout, a serialization
  failure, a brief DB connection exhaustion) sends the message to the dead-letter queue immediately. The
  outbox row is already `published_at IS NOT NULL`, there is no attempt counter, no delayed retry, and
  no code that replays the DLQ. DATA-05 (`docs/rules/data-and-messaging.md:11`) promises at-least-once
  delivery with the inbox for dedupe; this is at-most-once for any transient fault.
- Failure scenario: Postgres restarts for 5 s while the ingestion worker is consuming. Every event
  received in that window is dead-lettered, the only trace is a Warning log carrying the exception type
  name. The downstream state those events drive (feed items, counters) silently diverges.
  The integration test (`tests/AriadnevFeed.Ingestion.IntegrationTests/MessagingTests.cs:72-78`) only covers the unrecognised-envelope path, so this passes CI.
- Fix: distinguish poison (bad envelope, deserialization failure: DLQ now) from transient
  (everything else: requeue with a bounded retry, e.g. a retry queue with `x-message-ttl` and an
  `x-death` count check, then DLQ). Add an integration test where the processor throws once and the
  second delivery succeeds.

---

## Medium

### M1. `check-ci-contract.sh` passes a `required` job that can never fail, and trusts the caller's kind and file (reproduced)

- Repo: workspace. File: `policy/hooks/check-ci-contract.sh:71-75` (substring grep for `needs.*.result`/`toJSON(needs` and `success`), `:29-38` (triggers), `:78-82` (job `if` only); `.github/workflows/policy.yml:129-133` (kind and file come from caller inputs).
- What goes wrong:
  1. `run: echo "${{ toJSON(needs.*.result) }} success"` satisfies the check; that step always exits 0, so `required` is green whatever the other jobs did.
  2. `continue-on-error: true` on a job or step is not detected, nor `on.pull_request.types: [closed]`, which stops CI from running on opened or updated PRs.
  3. In CI the repo kind and the workflow path are the caller's `with:` inputs. A backend `ci.yml` that passes `repo-kind: opentofu` only has to contain `policy`, `verify`, `required`.
- Failure scenario: the reproduced file `ci-weak.yml` (job- and step-level `continue-on-error`, `types: [closed]`, echo-only `required`, kind `opentofu`) exits 0. The conformance gate runs this same script on develop's `ci.yml` (`scripts/check-conformance.sh:117-125`), so the gate would report "CI contract PASS" for a pipeline that cannot block a merge. This is a different gap from the accepted ADR 0003 residual: the policy job stays present and reports success.
- Fix: in the script, require the `required` step's `run` to match the exact accepted form (`jq -e 'all(. == "success")'` fed from `toJSON(needs.*.result)`); reject `continue-on-error` anywhere, `types:` on `pull_request` unless it includes `opened`, `synchronize` and `reopened`, and step-level `if: false`. In `policy.yml`, derive the kind from `.policy/repos.txt` using `github.repository` and fail if it differs from `inputs.repo-kind`; drop or fix `ci-file` to `.github/workflows/ci.yml`.

### M2. Commit/PR-title check skips every rule for any subject starting with `Merge ` or `Revert "` (reproduced)

- Repo: workspace. File: `policy/hooks/check-commit-msg.sh:26-29`; used for PR titles at `.github/workflows/policy.yml:99-103`.
- What goes wrong: the early `exit 0` also skips the AI-attribution, robot-marker, rule-code and phase-number checks. Accepted (reproduced): `Merge anything I like` + `Co-authored-by: Claude ...`; `Merge pull request #9: Generated with Claude Code, CORE-04, phase 2`.
- Failure scenario: a PR into `develop` titled `Merge the new feed parser` passes the title check. Squash merge uses the title as the commit subject, so a non-Conventional, possibly AI-attributed commit lands on `develop` (CORE-03, CORE-08). Real merge commits never reach this code in CI because `git rev-list --no-merges` already drops them (`policy.yml:91`).
- Fix: keep the exemption only for the commit-msg hook and only for git's exact generated subjects (`^Merge (branch|remote-tracking branch|pull request #[0-9]+) `, `^Revert ".*"$`); still run the AI and code checks on the body. For the PR-title step, call the script with a flag (or a separate entry) that has no exemption at all.

### M3. Frontend licence evaluator ignores parentheses and `WITH` exceptions, so denied terms pass (reproduced)

- Repo: frontend. File: `scripts/check-packages.sh:68-71`.
- What goes wrong: `gsub("[()]"; "")` flattens the expression before splitting on ` OR ` then ` AND `, which gives OR the lowest precedence regardless of grouping. `(MIT OR Apache-2.0) AND BUSL-1.1` returns true (reproduced). `split(" WITH ")[0]` drops the exception, so `Apache-2.0 WITH Commons-Clause` passes although `Commons-Clause` is on `.policy/licences-denied.txt`. That file is never read by this script (the backend checker subtracts it: `backend/tools/check-nuget.py:130-135`).
- Failure scenario: a new transitive dependency licensed `(MIT OR Apache-2.0) AND BUSL-1.1`, or `Apache-2.0 WITH Commons-Clause`, enters the lockfile; the `licences` job is green. That violates CORE-01 and the commercial-licence ban.
- Fix: parse SPDX properly (reuse the recursive-descent approach of `check-nuget.py`, e.g. a small Node script in the repo, or `spdx-expression-parse` if its licence fits), treat any `WITH` exception as needing explicit approval, and fail when any identifier or exception appears in `licences-denied.txt`. Add test inputs for both expressions above.

### M4. The gate's "Rulesets" check does not check the rules that block direct pushes or require CI

- Repo: workspace. File: `scripts/check-conformance.sh:182` (only `non_fast_forward` and `deletion`).
- What goes wrong: the gate reports `Rulesets | CORE-04 | PASS` even if the `pull_request` rule or `required_status_checks` (context `required`) is missing or the ruleset is in `evaluate` mode. The enforcement matrix lists the ruleset as the prevent mechanism for CORE-04 and GIT-04 (`docs/rules/enforcement-matrix.md:18,34`).
- Failure scenario: an apply with `enforce_checks = false` (see H1), or a ruleset edited in the GitHub UI, removes the required check. The gate stays green; merges into `develop`/`main` no longer wait for CI.
- Fix: also require `pull_request` and `required_status_checks` in `rules/branches/<branch>`, and assert the required context is `required` (`gh api .../rules/branches/main --jq '.[] | select(.type=="required_status_checks") | .parameters.required_status_checks[].context'`).

### M5. One unpublishable outbox row blocks all later events forever

- Repo: backend. File: `src/AriadnevFeed.Infrastructure/Platform/OutboxPublisher.cs:59-64` (always the oldest unpublished row, `LIMIT 1`) and `:42-46` (retry the same row every 2 s).
- What goes wrong: there is no attempt count, no error column, and no way to park a row. If one row can never be published (payload over RabbitMQ `max_message_size`, which closes the channel; a payload the broker rejects), every later event waits behind it.
- Failure scenario: an event with a large payload is enqueued. Each attempt closes the channel, the loop reconnects and picks the same row. The outbox backlog grows without bound and every consumer stops getting events; the only signal is a repeated Warning log.
- Fix: add `attempts` and `last_error` columns, skip rows over a threshold (or move them to a parked state with an alert/metric), and emit a metric for outbox age. Optionally batch more than one row per transaction.

### M6. Public `/v1/health` opens a new RabbitMQ connection on every request

- Repo: backend. Files: `src/AriadnevFeed.Infrastructure/Platform/RabbitMqHealth.cs:19-23`, `src/AriadnevFeed.ServiceDefaults/ServiceDefaultsExtensions.cs:40`, `src/AriadnevFeed.Api/Program.cs:42`.
- What goes wrong: the API maps `/v1/health` with every check, without authentication, caching or rate limiting. Each call does a full AMQP connection handshake, a Postgres query and a Valkey ping. The ingestion `GetStatus` RPC runs the same checks (`PlatformReadiness.cs:19`).
- Failure scenario: anyone sending a few hundred requests a second to `feed.ariadnev.com/v1/health` makes the API open broker connections as fast as it can. RabbitMQ hits its connection or file-descriptor limit, and the ingestion worker's outbox publisher and inbox consumer are refused on reconnect. One unauthenticated route can take down messaging.
- Fix: check the broker over a long-lived shared connection (or cache results with a short TTL, e.g. through a `HealthCheckPublisher`). Expose the dependency checks only on an internal port or host, and keep the public route to `/v1/alive`.

---

## Low

### L1. Agent-guard gaps on ordinary commands (reproduced)

- Repo: workspace. File: `policy/hooks/agent-guard.sh:160-167, 184-190, 146-149`.
- Allowed, all reproduced with the clone checked out on `develop`:
  - `git push origin HEAD` and `git push origin @`: a refspec is present, so the current-branch check is skipped and `HEAD` is not treated as protected.
  - `git commit --no-veri ...` and `git push --forc ...`: git accepts unambiguous long-option prefixes; the guard matches only full spellings.
  - `GIT_CONFIG_COUNT=1 GIT_CONFIG_KEY_0=core.hooksPath GIT_CONFIG_VALUE_0=/dev/null git commit ...` and `LEFTHOOK_EXCLUDE=...`.
  - `Edit` of `lefthook.yml` (dropping `extends`) or `.claude/settings.json` (removing the hook) is not asked about.
- Impact: the pre-push hook and the server ruleset still refuse a push to `develop`, so this is defence in depth. The first case is a command agents type routinely, not an evasion attempt.
- Fix: treat `HEAD`, `@` and `HEAD:` with no destination as the current branch. Match `--no-v*`, `--fo*`, `--force-w*`. Deny `GIT_CONFIG_(COUNT|KEY_|PARAMETERS)` together with `hooksPath`, and `LEFTHOOK_EXCLUDE`/`LEFTHOOK_SKIP`. Ask on edits to `lefthook.yml` and `.claude/settings.json`.

### L2. The develop merge-commit check runs after the merge and looks only at the tip

- Repo: workspace. File: `.github/workflows/policy.yml:112-124`.
- The `develop` ruleset allows `merge` (`infra/modules/github-repository/main.tf:49`), which the main back-merge needs. So a feature PR merged with a merge commit lands first and only turns the push run red. `github.sha` is the only commit inspected. This matches the "push-event check" mechanism in CORE-04, but the matrix lists CORE-04 as *prevent*.
- Fix: add a PR-time check in the policy job. When `head_ref != main` and `base_ref == develop`, fail if the PR contains merge commits. Also check every merge commit in `github.event.before..github.sha`. Mark the squash part of CORE-04 as *detect* in the matrix.

### L3. Pre-push branch-name check validates the local branch, not the pushed ref

- Repo: workspace. File: `policy/lefthook-base.yml:16-18`.
- `git push origin HEAD:Bad_Name` from a valid branch passes locally. CI catches it at PR time (`policy.yml:105-110`), so the only effect is later feedback.
- Fix: validate `remote_ref` from stdin in the same loop as `protected-branches`.

### L4. Gate "Required files" accepts a hook that never fires

- Repo: workspace. File: `scripts/check-conformance.sh:137-138`.
- The jq test checks the command string but not the `matcher`. `"matcher": "Read"` passes the gate while Bash, Write and Edit are unguarded.
- Fix: also require the matcher to cover `Bash`, `Write` and `Edit`.

### L5. Backend CI jobs have no `timeout-minutes`

- Repo: backend. File: `.github/workflows/ci.yml:23-116`. Workspace, frontend and infra set them. A hung Testcontainers or Docker step holds a runner for the 360-minute default and delays `required`.
- Fix: add timeouts in line with the other repos.

---

## Checked and found sound

- `policy.yml`: untrusted PR data (`title`, `head_ref`, `base_ref`, SHAs) only enters shell through `env:`. `permissions: {}` at the top with `contents: read` per job. `persist-credentials: false`. Tool downloads (yq, gitleaks, actionlint, zizmor, shellcheck, oasdiff) are checked by SHA-256. All actions are pinned to full SHAs. The bundle hash is checked before any `.policy/` script runs.
- `sync.sh`: refuses to run with a dirty `policy/` or `docs/rules`, writes only to `<target>/.policy`, and the CHECKSUMS/hash algorithm matches `policy.yml` and `workspace-common.sh:bundle_hash`.
- `check-branch-name.sh`: the main-only-from-`release`/`hotfix` rule and kebab/semver shapes are correct. Pre-push protected-ref loop reads `remote_ref` correctly.
- Agent guard: denies plain and `HEAD:develop` pushes, `+refspec`, `--all/--mirror`, `--no-verify`, `-n` bundles, `-c core.hooksPath`, `LEFTHOOK=0`, redirects/`tee`/`cp` into `.policy/`. Asks on ruleset/protection `gh api` writes and on `tofu apply/destroy`, including `-chdir`.
- `check-conformance.sh`: exit-code aggregation (`record_status`), bundle verification before dependent checks, pinned-SHA ancestry, API byte comparison against backend `origin/develop`.
- `probe-push-refusal.sh`: clones into a temporary directory, verifies the push URL, and only reports PASS on a GH013 ruleset rejection.
- Infra module: no `bypass_actors` on either ruleset. `deletion` and `non_fast_forward` on both branches. `main` allows only merge commits. `prevent_destroy`, `archive_on_destroy`, and visibility fixed to private. Default workflow token `read`, Actions may not approve PRs, SHA pinning required. State and plan encryption `enforced = true`.
- `review-plan.sh` refusals: delete/replace, repository create, and visibility/private/archived changes or unknowns are handled correctly (the H1 problem is in the change listing).
- Backend: the command pipeline is validate, then transaction, then handler. `Outbox.Enqueue` refuses to run outside a transaction. The outbox claim uses `FOR UPDATE SKIP LOCKED` with publisher confirms and `mandatory`, and commits only after the confirm. The inbox `ON CONFLICT DO NOTHING` and handler run in one transaction, with ack after commit. Message IDs are UUID v7. The partial index matches the claim query. CI checks `has-pending-model-changes`.
- OpenAPI: generated at build (`OpenApiGenerateDocuments`, copied to `api/openapi/v1.json`). CI rebuilds and runs `git diff --exit-code`. The contract test compares bytes. `oasdiff breaking` runs against the target-branch document, with `BASE_SHA` validated by regex. Spectral is pinned by digest.
- `check-nuget.py`: recursive SPDX parser, strict on `WITH`, denied licences subtracted, embedded licence files accepted only by hash, `VersionOverride` banned.
- Frontend: `server.ts` passes the original request as Paraglide documents when the router does not localise URLs (strategy is cookie, then header, then base, with no URL strategy). Unit tests cover cookie precedence, q-weights and unknown-locale fallback. The generated client is rebuilt and diffed in CI. The recorded hash in `openapi/SOURCE` is checked. `api-sync.sh` reads the contract from `origin/develop` objects, never the working tree.

## Unresolved questions

1. H2/M5: is DLQ-on-first-failure the intended semantics for this phase (no event types are registered in production yet)? If so, record it in DATA-05 or an ADR. Otherwise it needs fixing before the first real event.
2. M1: should the CI contract stay a "shape" check (review backs it) or become a strict template match? The matrix marks CORE-16 enforcement as review-heavy, but the gate reports it as PASS.
