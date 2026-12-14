---
phase: 3
title: "Phase 3: GitHub client, token and development stand-in"
status: pending
priority: P1
effort: 2d
dependencies: [2]
---

# Phase 3: GitHub client, token and development stand-in

## Goal

The Ingestion host has a GitHub client that reads repositories in batches of up to 100 node IDs through GraphQL and searches through the REST Search API. It keeps inside the rate limits and never exposes its token. It connects only to approved hosts through `AddressGuard`. The development stand-in answers the same calls so local runs and integration tests need no real token.

## Decisions used

D15 (token), D20 (exclusion list lives in this phase's options), D23 (stand-in fixtures).

## Context

- Limits from the research (`docs/roadmap/cost-and-limits.md`): GraphQL allows 5,000 points an hour per user token, and one `nodes(ids:)` call with up to 100 IDs measured at 1 point. Confirm current figures with `ak-docs-seeker` before coding. That includes the GraphQL point formula, the secondary limits, the REST search limit (believed to be 30 requests a minute and 1,000 results per query `[UNVERIFIED]`), whether fine-grained tokens can read public repositories through GraphQL `[UNVERIFIED]`, and the token-expiry response header `[UNVERIFIED]`.
- SEC-03 is enforced for the feed fetcher through `AddressGuard`, `UseProxy = false`, a 5-second connect timeout, a 20-second total timeout, at most 3 redirects and a 2 MiB cap (`backend/src/AriadnevFeed.Infrastructure/Ingestion/HttpFeedFetcher.cs`, `AddressGuard.cs`). The GitHub hosts are fixed rather than user-supplied, but the same guard applies (ADR 0037).
- Secrets: the AppHost maps parameters from environment aliases (`backend/src/AriadnevFeed.AppHost/SecretParameterAliases.cs:7-12`). Production uses compose secrets listed in `backend/deploy/host/secret-refs.txt` and mounted through `SecretsDirectory` key-per-file (`ServiceDefaults/SecretsDirectoryExtensions.cs`). The Ingestion service currently mounts three secrets (`compose.yaml:221-228`).
- The stand-in (`backend/tests/Support/GitHubStandIn/`) already serves OAuth and a development RSS feed, and the AppHost starts it with `--github-stand-in` (`StandInOptions.cs:7-9`, `AppHost/Program.cs:78-110`).

## Requirements

### Client

- `IGitHubRepositoryReader` (Application) has these methods:
  - `ReadByNodeIdsAsync(IReadOnlyList<string> nodeIds)` returns a result per ID: found (with the fields of the phase 2 table), missing (`null` node, which means gone or private), or renamed (a new `nameWithOwner`).
  - `ResolveByNamesAsync(IReadOnlyList<RepositoryFullName> names)` uses up to 50 `repository(owner:, name:)` aliases per query.
  - `SearchAsync(string query, int page)` uses REST `GET /search/repositories?sort=stars&order=desc&per_page=100`.
- Every GraphQL query asks for `rateLimit { cost remaining resetAt }`. The client records it and stops sending when `remaining` would fall below the reserve (`Repositories:GitHub:PointReserve`, default 500), waiting until `resetAt` (through `TimeProvider`).
- Secondary limits: on 403 or 429 with `Retry-After` or `x-ratelimit-reset`, wait as told; with neither, back off exponentially from 60 seconds. Never send two requests at once (one in flight per host).
- Limits: 5-second connect timeout, 30-second total timeout, no automatic redirects (GitHub API calls are not expected to redirect; a redirect is an error), a 5 MiB response cap, and `UseProxy = false`. Connect through `AddressGuard`.
- `Repositories:GitHub:ApiBaseUrl` must be `https://api.github.com/` outside Development. `RepositoriesOptionsValidator` refuses any other host, and refuses `AllowPrivateAddresses=true` outside Development, as `IngestionOptionsValidator` does.
- Headers: `User-Agent: AriadnevFeed/<version> (+https://feed.ariadnev.com)`, `Authorization: Bearer <token>`, `X-GitHub-Api-Version` pinned to the current documented version.

### Token (D15)

- Configuration key `Repositories:GitHub:Token`. The validator fails startup when `Repositories:Collection:Enabled` is true and the token is empty. `Enabled` defaults to false and is set to true in production compose and in the AppHost.
- Production: add row `DEPLOY_GITHUB_API_TOKEN  GITHUB_API_TOKEN  ingestion  optional` to `deploy/host/secret-refs.txt`. Add the compose secret `github_api_token` with target `Repositories__GitHub__Token` on the `ingestion` service only. Update `provision-secrets.sh` only if it does not read `secret-refs.txt` generically (check first).
- Local: AppHost parameter `github-api-token` with environment aliases `Parameters__github_api_token` and `GITHUB_API_TOKEN` in `SecretParameterAliases.cs`, passed to Ingestion only. With `--github-stand-in`, the stand-in issues its own development value and the real one is not needed.
- Never log it. Exception messages stored in `job_runs.detail` contain only the exception type and status code, never headers or bodies. A token-expiry gauge reports days left, never the value.

### Stand-in (D23)

- Add `POST /graphql` (answers `nodes`, `repository` aliases and `rateLimit` from fixtures) and `GET /search/repositories` (paged fixture results) to `GitHubStandInEndpoints.cs`.
- Fixtures: about 40 repositories with deterministic star counts, topics and languages, plus one missing node and one renamed node, under `tests/Support/GitHubStandIn/Fixtures/`.
- Options to simulate a secondary limit (one 403 with `Retry-After`) and a low `remaining`, used by the integration tests only.
- The AppHost points Ingestion's `Repositories:GitHub:ApiBaseUrl` at the stand-in when `--github-stand-in` is set, with `AllowPrivateAddresses=true` in Development only.

## Files (backend repo, owned by this phase)

- Create in `src/AriadnevFeed.Application/Repositories/`: `IGitHubRepositoryReader.cs`, `GitHubRepositoryData.cs`, `GitHubReadOutcome.cs`.
- Create in `src/AriadnevFeed.Infrastructure/Repositories/`: `GitHubClient.cs`, `GitHubGraphQlQueries.cs`, `GitHubRateBudget.cs`, `RepositoriesOptions.cs`, `RepositoriesOptionsValidator.cs`.
- Modify: `RepositoriesServices.cs` (registration), `RepositoriesTelemetry.cs` (GitHub instruments), `src/AriadnevFeed.AppHost/Program.cs`, `SecretParameterAliases.cs`, `deploy/host/secret-refs.txt`, `deploy/host/compose.yaml` (ingestion secret only), and `tests/Support/GitHubStandIn/*`.
- Tests:
  - `tests/AriadnevFeed.Application.Tests/Repositories/GitHubRateBudgetTests.cs` (unit).
  - `tests/AriadnevFeed.Ingestion.IntegrationTests/Repositories/GitHubClientIntegrationTests.cs`: against the stand-in. Batch mapping, missing and renamed nodes, reserve stop and resume, `Retry-After` honoured, a blocked loopback target outside Development, the response cap, and the token absent from captured logs, activity tags and `job_runs.detail`.
  - `tests/AriadnevFeed.Ingestion.IntegrationTests/Repositories/RepositoriesConfigurationTests.cs`: the validator rules.
  - Extend `tests/AriadnevFeed.Api.ContractTests/AppHostSecretParameterAliasTests.cs` for the new alias.

## Metrics (`AriadnevFeed.Repositories` meter)

- `ariadnevfeed.repositories.github.requests` (counter; tags `api` = `graphql`/`search`, `outcome` = `ok`/`rate_limited`/`failed`)
- `ariadnevfeed.repositories.github.points_remaining` (gauge)
- `ariadnevfeed.repositories.github.token_expires_in_days` (gauge; only when GitHub sends the header)

The HTTP client spans come from the standard instrumentation (OBS-04). No custom span is added for a single request.

## Steps

1. Branch `feature/github-repository-client`. Look up the current GitHub docs and record the figures you used in the phase report.
2. Write the options, the validator, the client and the budget, then the stand-in endpoints and fixtures.
3. Wire the AppHost and deploy secrets. Run `bash deploy/host/tests/*` if the deploy-scripts job runs them (check `ci.yml` job `deploy-scripts`).
4. Write the tests and run the checks. Open a PR, and merge once CI is green.

## Verification

- `dotnet test tests/AriadnevFeed.Application.Tests tests/AriadnevFeed.Api.ContractTests`
- `ak host gate -- dotnet test tests/AriadnevFeed.Ingestion.IntegrationTests --filter FullyQualifiedName~Repositories`
- `lefthook run pre-commit` (gitleaks on staged files)
- `shellcheck deploy/host/*.sh` if any script changed

## Acceptance criteria

- [ ] The integration tests prove batching, rate-budget stop and resume, `Retry-After`, the address guard, the size cap and that the token never leaks.
- [ ] Ingestion refuses to start with collection enabled and no token, and refuses a non-GitHub API host outside Development.
- [ ] Only the `ingestion` compose service mounts `github_api_token`.
- [ ] `aspire run ... -- --github-stand-in` starts with no real token.

## Docs impact

- Workspace `docs/rules/security.md`: extend the SEC-03 paragraph to name the GitHub client and its limits. `docs/rules/observability.md`: add the `AriadnevFeed.Repositories` meter. Both in English and Vietnamese, in one workspace PR made in this phase.
- Backend `README.md` and `docs/runbooks/hosting-on-asus.md`: name the variable `GITHUB_API_TOKEN` and the rotation steps, never a value (CORE-06).

## Risk

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| The fine-grained token cannot read public data through GraphQL | Low | Medium | Verify first. The fallback is a classic token with no scopes, which needs the owner's agreement (D15) |
| The token expires unnoticed | Medium | High: collection stops | Expiry gauge, sweep-coverage metric (phase 4) and rotation runbook |
| HTTP logging writes the `Authorization` header | Low | High | Integration test captures every log level and fails on the token value |

## Rollback

Revert the PR. Collection is still disabled by default, so nothing runs in production until phase 4 ships in R1.
