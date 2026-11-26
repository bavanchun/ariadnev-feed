# Enforcement matrix

One row for every rule code in `00-core.md` and the topic files. Conformance tooling reads this file to name the rule a violation broke, so keep the row format.

Levels:

- **prevent**: a mechanism stops the action itself (local hook, agent guard) or stops it reaching a protected branch (ruleset plus the required check).
- **detect**: the violation is found only after it exists, or the author of a change can bypass the mechanism (push-event check, conformance gate, anything the pull request itself defines).
- **review**: only a person or an agent reading the change can tell. The last column says why no tool can.

Mechanism names: `hook` is a lefthook git hook from `.policy/lefthook-base.yml`; `policy job` is the shared workflow `.github/workflows/policy.yml`; `agent guard` is `.policy/hooks/agent-guard.sh` wired in `.claude/settings.json` (Claude Code only); `gate` is the workspace conformance script; `ruleset` is the GitHub ruleset managed from the `infra` repo.

| Code | Mechanism | Configuration | Level | Why a tool cannot do more |
|---|---|---|---|---|
| CORE-01 | `licences` CI job with licence and package-name lists | `backend/tools/check-packages.sh`, `backend/tools/check-licences.sh`, `frontend/scripts/check-packages.sh`, `.policy/licences-*.txt`, `.policy/packages-denied.txt` | prevent | Images, binaries, providers and actions have no machine-readable licence source (DEP-04). |
| CORE-02 | `hook` pre-push; `policy job` branch step | `.policy/hooks/check-branch-name.sh`, `.policy/lefthook-base.yml` | prevent | |
| CORE-03 | `hook` commit-msg; `policy job` commit and title steps | `.policy/hooks/check-commit-msg.sh` | prevent | Only the subject git itself writes for a merge (for example `Merge branch 'main' into develop`) skips the format check in the commit-msg hook; pull request titles get no exemption. |
| CORE-04 | `ruleset`; `hook` pre-push; `agent guard` deny; `policy job` push-event merge check | `infra/stacks/github`, `.policy/lefthook-base.yml`, `.policy/hooks/agent-guard.sh`, `.github/workflows/policy.yml` | prevent | Agents verify GitHub's refusal only through the [script approved in ADR 0021](../adr/0021-allow-scripted-direct-push-refusal-probe.md). |
| CORE-05 | `agent guard` ask on `gh pr merge` into `main` | `.policy/hooks/agent-guard.sh` | review | The account is shared and approvals are 0, so GitHub cannot tell the owner's agreement from anyone's; the guard works in Claude Code only. |
| CORE-06 | gitleaks in `hook` pre-commit and in `policy job`; dotenv patterns in `.gitignore` | `.policy/gitleaks.toml`, `.gitignore` | prevent | |
| CORE-07 | `check-docs-parity.sh` for translations | `.policy/check-docs-parity.sh` | detect | The language of code and comments needs a reader; parity checks only presence and hash. |
| CORE-08 | `hook` commit-msg rejects codes in messages | `.policy/hooks/check-commit-msg.sh` | review | File names, test names and comments are free text; a pattern would flag legitimate words. |
| CORE-09 | Central package management, lock files, `packageManager`, frozen installs | `backend/Directory.Packages.props`, `frontend/package.json`, CI install commands | detect | Whether a downloaded script was read and its checksum recorded is an act, not a file. |
| CORE-10 | none | | review | Intent is not visible in a diff; a placeholder and a real value look alike to a tool. |
| CORE-11 | File ownership table in the plan | `plans/*/plan.md` | review | Scope belongs to the task, which only the task text defines. |
| CORE-12 | `required` CI check; `check-docs-parity.sh` | each repo's `ci.yml` | detect | Whether every affected document was found and updated needs a reader. |
| CORE-13 | `agent guard` deny on hook bypass; contract check on removed jobs | `.policy/hooks/agent-guard.sh`, `.policy/hooks/check-ci-contract.sh` | detect | Loosening a test or an analyzer setting has no fixed signature. |
| CORE-14 | zizmor `unpinned-uses` audit in `policy job` | `.github/workflows/policy.yml` | prevent | |
| CORE-15 | bundle hash in `policy job`; `agent guard` deny on writes; `gate` | `.github/workflows/policy.yml`, `.policy/hooks/agent-guard.sh` | prevent | |
| CORE-16 | `check-ci-contract.sh` in `policy job`; `agent guard` ask; `gate` | `.policy/hooks/check-ci-contract.sh`, `.policy/ci-required-jobs.txt` | detect | A pull request defines its own workflow, so it can drop the `policy` job; only the gate notices afterwards. |
| GIT-01 | `ruleset`; branch-name check | `infra/stacks/github`, `.policy/hooks/check-branch-name.sh` | prevent | |
| GIT-02 | branch-name check | `.policy/hooks/check-branch-name.sh` | review | A tool can check the shape `release/x.y.z`, not that the number is the right next one. |
| GIT-03 | git-cliff configuration | `cliff.toml` in each repo | review | Nobody can prove a changelog was not edited by hand without regenerating and diffing at release time. |
| GIT-04 | `agent guard` ask on merge into `main`; `ruleset` requires `required`; review of the pull request description (quoted owner agreement for the repository and version) | `.policy/hooks/agent-guard.sh`, `infra/stacks/github` | prevent | |
| GIT-05 | none | | review | A dependency-update pull request has no mark a tool can read until the update bot arrives. |
| GIT-06 | hash check in `policy job`; `gate` compares each repo with its pinned SHA | `.github/workflows/policy.yml`, `scripts/check-conformance.sh` | detect | |
| BE-01 | architecture test project | `backend/tests/AriadnevFeed.ArchitectureTests` | prevent | |
| BE-02 | architecture test project | `backend/tests/AriadnevFeed.ArchitectureTests` | review | Tests can forbid project references; whether a folder is a sensible module is a judgement. |
| BE-03 | package-name check | `backend/tools/check-packages.sh`, `.policy/packages-denied.txt` | detect | A hand-written dispatcher that copies a denied library's design passes the name check. |
| BE-04 | architecture test project | `backend/tests/AriadnevFeed.ArchitectureTests` | prevent | |
| BE-05 | build properties; warning-free build | `backend/Directory.Build.props` | prevent | |
| BE-06 | AppHost build in CI | `backend/src/AriadnevFeed.AppHost` | review | CI builds the AppHost but cannot start the full container stack on a hosted runner. |
| API-01 | contract test; OpenAPI diff | `backend/tests/AriadnevFeed.Api.ContractTests` | prevent | |
| API-02 | contract and integration tests | `backend/tests/AriadnevFeed.Api.ContractTests` | prevent | |
| API-03 | contract test on the root resource | `backend/tests/AriadnevFeed.Api.ContractTests` | review | Tests cover the root resource only; each new resource's links need a reader. |
| API-04 | integration test | `backend/tests/AriadnevFeed.Api.IntegrationTests` | review | Tests cover chosen error paths, not every endpoint. |
| API-05 | integration tests for cursor pagination | `backend/tests/AriadnevFeed.Api.IntegrationTests/Feed/FeedApiTests.cs`, `backend/tests/AriadnevFeed.Ingestion.IntegrationTests/Feed/FeedReadModelIntegrationTests.cs` | detect/review | Tests verify existing collection endpoints; cursor against offset remains a design check on each new endpoint. |
| API-06 | integration tests for `ETag` and `If-None-Match` | `backend/tests/AriadnevFeed.Api.IntegrationTests/HypermediaTests.cs`, `backend/tests/AriadnevFeed.Api.IntegrationTests/Feed/FeedApiTests.cs` | detect/review | Tests verify cacheable endpoints; which future resources are cacheable remains a per-resource decision. |
| API-07 | none | | review | Which routes are rate limited is a per-route decision. |
| API-08 | `contract` CI job regenerates and diffs | `backend/.github/workflows/ci.yml`, `backend/api/openapi/v1.json` | prevent | |
| API-09 | `contract` jobs in both repos; `gate` compares the two copies | `backend/.github/workflows/ci.yml`, `frontend/.github/workflows/ci.yml`, `frontend/scripts/api-sync.sh` | detect | |
| DATA-01 | schema-ownership architecture tests; shared-transaction integration tests | `backend/tests/AriadnevFeed.ArchitectureTests/SchemaOwnershipTests.cs`, `backend/tests/AriadnevFeed.ArchitectureTests/FeedModuleTests.cs`, `backend/tests/AriadnevFeed.Ingestion.IntegrationTests/SharedTransactionTests.cs` | prevent/review | Architecture tests enforce EF model schema ownership and module boundaries; raw SQL queries and manual migrations still need a reader. |
| DATA-02 | key convention in the `DbContext` | `backend/src/AriadnevFeed.Infrastructure` | review | A new entity can opt out of the convention in code a tool does not model. |
| DATA-03 | per-context migration check in the `build` CI job | `backend/tools/check-migrations.sh`, `backend/.github/workflows/ci.yml` | review | Whether a partitioned table was written as SQL is a judgement about the migration. |
| DATA-04 | none | | review | A backup is an act on a database, not a file in the repo. |
| DATA-05 | integration tests for outbox parking, inbox retry/dead-lettering, idempotency, and trace propagation | `backend/tests/AriadnevFeed.Ingestion.IntegrationTests/{MessagingTests,InboxDeliveryTests,OutboxDeliveryTests,SharedTransactionTests}.cs`, `backend/tests/AriadnevFeed.Ingestion.IntegrationTests/Feed/FeedReadModelIntegrationTests.cs` | prevent | |
| DATA-06 | none | | review | No proto breaking-change linter is chosen yet; add one to CI when the first module proto lands. |
| FE-01 | scaffold and build | `frontend/.github/workflows/ci.yml` | review | A build proves the app compiles, not that every page renders on the server. |
| FE-02 | unit test and server-only build marker; e2e without a backend in CI; local journey | `frontend/tests/unit/bff-server-only.test.ts`, `frontend/tests/e2e/bff/bff.spec.ts`, `frontend/tests/e2e/journey/` | prevent/review | CI has no backend and visits only some paths; the journey runs locally, and a direct call in unvisited code needs a reader. |
| FE-03 | unit test; e2e storage and bundle checks in CI; local signed-in journey | `frontend/tests/unit/bff-server-only.test.ts`, `frontend/tests/e2e/bff/bff.spec.ts`, `frontend/tests/e2e/journey/signed-in.spec.ts` | prevent/review | The checks with a real session run only locally and cover only the paths they visit. |
| FE-04 | `contract` CI job regenerates and diffs | `frontend/.github/workflows/ci.yml` | prevent | |
| FE-05 | typed message keys | `frontend` message catalogue | review | A literal string in JSX is not a type error. |
| FE-06 | token parity, raw-colour, arbitrary-value and motion-token unit tests | `frontend/tests/unit/{tokens,no-raw-colours,no-arbitrary-values,motion-tokens}.test.ts` | prevent/review | The tests catch known forms; whether a value duplicates a token by another route needs a reader. |
| FE-07 | Playwright `reduced-motion` project | `frontend/playwright.config.ts`, `frontend/tests/e2e/` specs tagged `@motion` | prevent/review | Only visited animations are covered. |
| FE-08 | lint import boundary | `frontend/biome.json` | prevent | |
| TEST-01 | CI jobs per layer; `gate` | each repo's `ci.yml` | detect | |
| TEST-02 | `required` CI check runs the whole suite | each repo's `ci.yml` | review | "Weaker" is a judgement about meaning. |
| TEST-03 | integration test projects | `backend/tests/*IntegrationTests` | review | A mock inside an integration test project is legal code. |
| TEST-04 | k6 thresholds | `backend/load/smoke.js` | review | It runs at the release gate, which is a human step. |
| SEC-01 | gitleaks in `hook` and `policy job` | `.policy/gitleaks.toml` | prevent | |
| SEC-02 | none yet | | review | The feature does not exist; its pull request adds the test. |
| SEC-03 | integration tests for `AddressGuard`, size/timeout limits, and non-Development override guard | `backend/tests/AriadnevFeed.Ingestion.IntegrationTests/Ingestion/{HttpFeedFetcherIntegrationTests,IngestionConfigurationTests,IngestionPipelineIntegrationTests}.cs` | prevent/review | Enforced on the feed fetcher; future outbound fetchers (such as custom AI endpoints) must wire the same guard and add tests. |
| SEC-04 | integration tests for the backend sign-in cookie (`__Host-ariadnev-signin`); unit tests for the BFF cookies; local browser journey for the session cookie | `backend/tests/AriadnevFeed.Api.IntegrationTests/Identity/{GitHubSignInFlowTests,OAuthSecurityTests}.cs`, `frontend/tests/unit/{bff-cookie,auth-sign-in}.test.ts`, `frontend/tests/e2e/journey/signed-in.spec.ts` | detect/review | The tests cover the cookies that exist today, and the browser check runs only locally; a new cookie needs a reader. |
| SEC-05 | none yet | | review | Same as SEC-02. |
| SEC-06 | secret scan; infra review | `.policy/gitleaks.toml` | review | Token scope is a setting on the provider, outside the repo. |
| OBS-01 | `ServiceDefaults` project | `backend/src/AriadnevFeed.ServiceDefaults` | review | Export is configured in code and checked by running the stack. |
| OBS-02 | log privacy assertion on sign-in flow; review | `backend/tests/AriadnevFeed.Api.IntegrationTests/Identity/GitHubSignInFlowTests.cs` | review | Whether arbitrary log lines hold personal data depends on meaning. |
| OBS-03 | integration tests assert public liveness (`/v1/health`) and internal management readiness (`/v1/health/ready`) | `backend/tests/AriadnevFeed.Api.IntegrationTests/ApiHealthTests.cs`, `backend/tests/AriadnevFeed.Ingestion.IntegrationTests/HealthTests.cs` | prevent | |
| OBS-04 | integration tests verify messaging and ingestion span trace linkage; review | `backend/tests/AriadnevFeed.Ingestion.IntegrationTests/InboxDeliveryTests.cs`, `backend/tests/AriadnevFeed.Ingestion.IntegrationTests/Feed/FeedReadModelIntegrationTests.cs` | review | Span naming is a convention with no analyzer in the current stack. |
| DEP-01 | `licences` CI job | `backend/tools/check-packages.sh`, `backend/tools/check-licences.sh`, `frontend/scripts/check-packages.sh` | prevent | |
| DEP-02 | package check fails on `VersionOverride`; locked restore | `backend/tools/check-packages.sh`, `backend/.github/workflows/ci.yml` | prevent | |
| DEP-03 | frozen install in CI | `frontend/.github/workflows/ci.yml` | prevent | |
| DEP-04 | none | | review | No machine-readable licence source exists for images, binaries or providers. |
| DEP-05 | Renovate shared preset and per-repo config; `policy job` and `licences` CI checks; review | `renovate/default.json`, `renovate.json` in each repo | detect/review | Renovate automates proposals under the shared rules, while owner merge approval (GIT-05), workflow approval (CORE-16) and manual image/binary updates stay review-enforced. |
| DOC-01 | `gate` checks required files | `scripts/check-conformance.sh` | review | The gate checks that files exist, not that a document sits in the right folder by topic. |
| DOC-02 | `check-docs-parity.sh` in `policy job` and `docs` job | `.policy/check-docs-parity.sh` | prevent | |
| DOC-03 | none | | review | Whether a change is architectural is a judgement. |
| DOC-04 | `docs` CI job counts lines | `.github/workflows/ci.yml` | prevent | |
| AGENT-01 | none | | review | A tool cannot see which skill an agent chose. |
| AGENT-02 | none | | review | A tool cannot see what an agent read. |
| AGENT-03 | `agent guard` deny on bypass flags | `.policy/hooks/agent-guard.sh` | review | The guard blocks known bypasses; stopping to report is a behaviour. |
| AGENT-04 | file ownership in the plan | `plans/*/plan.md` | review | Same as CORE-11. |
| AGENT-05 | git hooks, `policy job`, `gate` | `.policy/lefthook-base.yml`, `.github/workflows/policy.yml` | detect | |
