# Stage 1A Exit Evidence Report

- **Date (UTC):** `2026-11-23`
- **Backend revision verified:** `ae9ce24cee8da3478b1d620a6454297f286f0c2a` (`bavanchun/ariadnev-feed-backend` `develop`)
- **Workspace revision verified:** `998a153c188c1212abdde6175b054926df2bf8e0` (`bavanchun/ariadnev-feed` `develop`)
- **Overall status:** Core backend slice, live RSS ingestion, outbox/RabbitMQ delivery, Grafana Tempo distributed trace, development stand-in OIDC sign-in, and k6 smoke load test all **passed** on post-hardening `develop` (`ae9ce24c`). Two items remain **pending**:
  1. **Step 7b — Real GitHub OAuth sign-in:** **pending the owner (Owner Prerequisites 1 & 3)** (`GITHUB_OAUTH_CLIENT_ID` and `GITHUB_OAUTH_CLIENT_SECRET` are not yet in `ak secrets`, and one real GitHub sign-in has not yet been completed).
  2. **Step 9 — Renovate Dependency Dashboards & first PRs:** **pending (Mend queue)** (the owner installed the Renovate GitHub App for All repositories around `19:0x +07`; as of `2026-11-23T14:25:36Z` / `21:25 +07`, Mend's queue has not yet opened Dependency Dashboard issues across the four repositories; zero `renovate/configure` onboarding PRs exist).

## Merged Pull Requests Covered

| Repo | PR | Merge SHA | Summary |
|---|---|---|---|
| `bavanchun/ariadnev-feed-backend` | [#15](https://github.com/bavanchun/ariadnev-feed-backend/pull/15) | `9d9f7b688d734f3113057caf95c6a89190cf3646` | Generalise the HAL-FORMS resource layer |
| `bavanchun/ariadnev-feed-backend` | [#16](https://github.com/bavanchun/ariadnev-feed-backend/pull/16) | `0a8bd78b1c5e18163bb374387b1365e97902aed2` | Configure Renovate (`nuget`, `github-actions`) |
| `bavanchun/ariadnev-feed-backend` | [#17](https://github.com/bavanchun/ariadnev-feed-backend/pull/17) | `57187656c24ed57dbcd3ee15717c223cc0ae2e1d` | Harden outbox/inbox delivery, parking, and W3C trace context (fixes #8, #9) |
| `bavanchun/ariadnev-feed-backend` | [#18](https://github.com/bavanchun/ariadnev-feed-backend/pull/18) | `f7f1ba7c5505e89204eec4f15ebfa8f93a817101` | Split public liveness and internal management readiness checks (fixes #10) |
| `bavanchun/ariadnev-feed-backend` | [#19](https://github.com/bavanchun/ariadnev-feed-backend/pull/19) | `132f7fbe4ebbc84b6de7b92723c91d42f3a2f900` | Module databases, shared `UnitOfWork` transaction, `tools/check-migrations.sh`, CI timeouts (fixes #12) |
| `bavanchun/ariadnev-feed-backend` | [#20](https://github.com/bavanchun/ariadnev-feed-backend/pull/20) | `8a492d277cf4917659f3696fb26e770e4e6594ab` | Re-sync shared policy bundle (`998a153c`, `OFL-1.1` + `0BSD`) |
| `bavanchun/ariadnev-feed-backend` | [#21](https://github.com/bavanchun/ariadnev-feed-backend/pull/21) | `80b08bbfeeb462d65f7422cc0661f1f6a1aa316b` | RSS ingestion module (`AddressGuard`, polite polling, outbox event) |
| `bavanchun/ariadnev-feed-backend` | [#22](https://github.com/bavanchun/ariadnev-feed-backend/pull/22) | `507324c5c41de85222e58122ac192bf5524ca39b` | GitHub sign-in through ASP.NET Core Identity and OpenIddict |
| `bavanchun/ariadnev-feed-backend` | [#23](https://github.com/bavanchun/ariadnev-feed-backend/pull/23) | `08d8d728e98a3a556300a0076512b29a153761b4` | Feed read model (`feed` schema), approved `web.dev Blog` source, Happy Eyeballs in `AddressGuard` |
| `bavanchun/ariadnev-feed-backend` | [#24](https://github.com/bavanchun/ariadnev-feed-backend/pull/24) | `724076d6311edc090f31b0fc4a8eaab101109a4c` | Harden inbox retry/replay reset, single-span messaging telemetry, parked outbox index, HAL ETag, management listener |
| `bavanchun/ariadnev-feed-backend` | [#25](https://github.com/bavanchun/ariadnev-feed-backend/pull/25) | `e8e7f42b942bb40537235f89ffe7f3bd11cdaf35` | Serve `GET /v1/feed/items`, `GET /v1/feed/items/{id}`, `GET /v1/me`, updated `GET /v1`, regenerated OpenAPI 3.1 |
| `bavanchun/ariadnev-feed-backend` | [#26](https://github.com/bavanchun/ariadnev-feed-backend/pull/26) | `ae9ce24cee8da3478b1d620a6454297f286f0c2a` | Harden feed fetching (`UseProxy = false`, `FeedEntryLimits`, `192.88.99.0/24`, batch claim lease, transport backoff), identity startup/session/concurrency, POSIX AppHost secret aliases, and OpenAPI `304`/cache-header/`language` enum metadata |
| `bavanchun/ariadnev-feed` | [#26](https://github.com/bavanchun/ariadnev-feed/pull/26) | `10e8eb7a1851018c5a233cc77c56d4e1ce152085` | Shared Renovate preset and ADR 0025 |
| `bavanchun/ariadnev-feed` | [#27](https://github.com/bavanchun/ariadnev-feed/pull/27) | `998a153c188c1212abdde6175b054926df2bf8e0` | Allow `0BSD` licence and ADR 0028 |
| `bavanchun/ariadnev-feed-infra` | [#9](https://github.com/bavanchun/ariadnev-feed-infra/pull/9) | `228e32d038f5f58677713e52eb9f82b1afec6da3` | Configure Renovate (`terraform`, `github-actions`) |
| `bavanchun/ariadnev-feed-infra` | [#10](https://github.com/bavanchun/ariadnev-feed-infra/pull/10) | `14d1b9892bce55c7600aeff3daf9ed129271cf88` | Re-sync shared policy bundle (`998a153c`) |

## Scope Extension Record

- **`src/AriadnevFeed.Infrastructure/Ingestion/AddressGuard.cs` in `backend#23` (`08d8d728`, Phase 7 — Feed read model)**: `AddressGuard.cs` belonged to Phase 5's file ownership, but live dual-stack feed testing (`web.dev Blog`) during Phase 7 failed when IPv6 routes were unreachable from the host. With orchestrator approval (`a-p07-a01-03`), `backend#23` added RFC 8305 Happy Eyeballs interleaved connection attempts after SSRF address validation, accompanied by unit and integration tests, keeping Phase 5's SSRF invariants intact.

## 1. Clean Test Baseline (Backend `ae9ce24c`)

Commands run in `/Users/vchun/Codes/My-projects/AriadnevFeed-worktrees/backend-first-backend-slice`:

```bash
DOTNET_SYSTEM_NET_DISABLEIPV6=1 dotnet restore AriadnevFeed.slnx --locked-mode --disable-build-servers
dotnet build AriadnevFeed.slnx --no-restore --disable-build-servers -warnaserror
dotnet format AriadnevFeed.slnx --no-restore --verify-no-changes
DOTNET_EF=/Users/vchun/Codes/My-projects/AriadnevFeed/backend/.local/bin/dotnet-ef bash tools/check-migrations.sh
dotnet test --solution AriadnevFeed.slnx --no-build
```

Observed results:

- **Restore (`--locked-mode`)**: Passed (all 15 projects restored).
- **Build (`-warnaserror`)**: `Build succeeded. 0 Warning(s), 0 Error(s)` (OpenAPI `v1.json` generated cleanly).
- **Format (`--verify-no-changes`)**: Passed (exit 0).
- **Migrations (`tools/check-migrations.sh`)**: All four module `DbContext`s clean (`PlatformDbContext`, `IngestionDbContext`, `IdentityDbContext`, `FeedDbContext`: `No changes have been made to the model since the last migration.`).
- **Tests (`dotnet test --solution AriadnevFeed.slnx --no-build`)**: **244/244 passed** (`0` failed, `0` skipped, duration `1m 07s 637ms`) across all six test projects:
  - `AriadnevFeed.Domain.Tests` (`1s 195ms`)
  - `AriadnevFeed.Application.Tests` (`1s 230ms`)
  - `AriadnevFeed.Api.ContractTests` (`2s 527ms`)
  - `AriadnevFeed.ArchitectureTests` (`2s 822ms`)
  - `AriadnevFeed.Api.IntegrationTests` (`47s 518ms`)
  - `AriadnevFeed.Ingestion.IntegrationTests` (`1m 07s 406ms`)
- **Non-blocking test stability observation**: On an earlier parallel full-solution run under Docker contention, `HttpFeedFetcherIntegrationTests.MapsMidBodyConnectionResetAndCorruptCompressedBodyToTransportFailure` failed once (`Expected: Transport, Actual: HttpStatus`) because Kestrel's immediate `context.Abort()` delivered a loopback TCP RST before `SocketsHttpHandler.SendAsync(..., ResponseHeadersRead)` finished reading headers, wrapping the socket reset as `HttpRequestException` rather than `IOException`; it passed 5/5 isolated retries and passed on subsequent full runs.

## 2–3. AppHost Startup (`--github-stand-in`) and Vault Check

- Vault secret ref check (`ak secrets list --json`, ref names only — no values printed): `ARIADNEV_WEB_CLIENT_SECRET` is present; `GITHUB_OAUTH_CLIENT_ID` and `GITHUB_OAUTH_CLIENT_SECRET` are absent.
- **POSIX secret alias validation (`backend#26`)**: AppHost was launched with an ephemeral per-run in-memory POSIX environment variable `Parameters__web_client_secret` (never written to disk, printed, or committed; `ak secrets run` still requires a manual TTY exec grant in worktrees). `SecretParameterAliases` resolved `Parameters__web_client_secret` into `Parameters:web-client-secret` cleanly (`web-client-secret` resource `Running` / `Healthy`), and the BFF client token exchange in Step 7a succeeded against that resolved secret.
- Started Aspire AppHost with `--detach --no-build --non-interactive --apphost src/AriadnevFeed.AppHost/AriadnevFeed.AppHost.csproj -- --github-stand-in`.
- Resource health verified via `aspire wait` and `aspire resources --non-interactive`:
  - `postgres` (`platform`): `Running` / `Healthy` (`4.0s`)
  - `valkey`: `Running` / `Healthy` (`0.0s`)
  - `broker`: `Running` / `Healthy` (`2.9s`)
  - `otel-lgtm`: `Running` / `Healthy` (`3.9s`)
  - `github-stand-in`: `Running` / `Healthy` (`0.0s`)
  - `ingestion`: `Running` / `Healthy` (`0.0s`)
  - `api`: `Running` / `Healthy` (`1.8s`, public `http://localhost:18081`, management listener `http://localhost:15342`)
  - `web-client-secret`: `Running` / `Healthy`; `platform-backup` and `platform-migration`: exited `0`.

## 4. RSS Path Verification

Commands run against `http://localhost:18081`:

```bash
curl --fail -sS -H 'Accept: application/prs.hal-forms+json' 'http://localhost:18081/v1/feed/items?limit=5'
curl --fail -sS -D - -H 'Accept: application/prs.hal-forms+json' 'http://localhost:18081/v1/feed/items/01a208d4-0104-7b7c-8531-dc2bc8449ad9'
curl -sS -o /dev/null -w "HTTP %{http_code}\n" -H 'Accept: application/prs.hal-forms+json' -H 'If-None-Match: "_8P4sGhuejuOAgtxbABZounmslQ4kMzRAul2WyJGD0I"' 'http://localhost:18081/v1/feed/items/01a208d4-0104-7b7c-8531-dc2bc8449ad9'
```

Observed results:

- `GET /v1/feed/items?limit=5` returned `200 OK` with `pageSize: 5`, `_links.self` (`/v1/feed/items?limit=5`), `_links.next` (`/v1/feed/items?cursor=AQjfBNH6ERgAAaII1AE6ddOh-HgtBQXohA&limit=5`), and five live `web.dev Blog` items (`10` total ingested into `feed.items`).
- Verified item:
  - **Item ID (`feed_item_id`)**: `01a208d4-0104-7b7c-8531-dc2bc8449ad9`
  - **Title**: `New to the web platform in September`
  - **`_links.self.href`**: `/v1/feed/items/01a208d4-0104-7b7c-8531-dc2bc8449ad9`
  - **`_links.original.href`**: `https://web.dev/blog/web-platform-09-2026?hl=en` (`type: text/html`)
  - **`_embedded.source`**: `web.dev Blog` (`id: 01a208d3-faae-7295-aa6f-f95c47e99a33`, `siteUrl: https://web.dev/blog/`)
- Detail response headers: `Content-Type: application/prs.hal-forms+json`, `Cache-Control: public, max-age=60`, `ETag: "_8P4sGhuejuOAgtxbABZounmslQ4kMzRAul2WyJGD0I"`, `Vary: Accept`.
- Conditional `GET` with matching `If-None-Match`: `HTTP 304`.

## 5. Outbox and RabbitMQ Verification

- **PostgreSQL (`platform.outbox_messages` and `feed.items`)**:
  - `feed.items` count: `10`.
  - `platform.outbox_messages`: `10` total rows, `10` published (`published_at IS NOT NULL`), `0` parked (`parked_at IS NULL`).
  - Matching outbox row for `01a208d4-0104-7b7c-8531-dc2bc8449ad9` (`external_id = https://web.dev/blog/web-platform-09-2026?hl=en`):
    - `outbox_id`: `01a208d3-ffa7-7650-ad13-af9c841ae383`
    - `event_name`: `ingestion.feed-entry-discovered.v1`
    - `published_at`: `2026-11-23 14:34:01.323532+00` (`IS NOT NULL`)
    - `parked_at`: `NULL`, `attempts`: `0`
    - `trace_parent`: `00-e93c08dddf2eb347c948a8643b5c2907-638019cffdc626b9-03`
- **RabbitMQ (`rabbitmqctl list_queues name messages messages_ready messages_unacknowledged consumers`)**:
  - `platform.events`: `0` messages (`0` ready, `0` unacknowledged, `1` consumer)
  - `platform.events.retry`: `0` messages (`0` ready, `0` unacknowledged, `0` consumers)
  - `platform.events.dead`: `0` messages (`0` ready, `0` unacknowledged, `0` consumers)

## 6. Distributed Trace in Grafana Tempo

- **Trace ID**: `e93c08dddf2eb347c948a8643b5c2907` (duration `1.59s`, `112` spans total, `42` Npgsql spans executing `feed.*` SQL):
  - `1x` `ingestion` / `AriadnevFeed.Ingestion` / `poll feed source`
  - `1x` `ingestion` / `System.Net.Http` / `GET`
  - `10x` `ingestion` / `AriadnevFeed.Platform.Messaging` / `send platform.events`
  - `10x` `ingestion` / `AriadnevFeed.Platform.Messaging` / `process platform.events` (direct child of `send platform.events`, zero duplicate `RabbitMQ.Client.*` spans)
  - `90x` `ingestion` / `Npgsql` / `postgresql`
- **Screenshot**: [rss-trace-tempo.png](assets/rss-trace-tempo.png) (captured via headless Chromium from Grafana Explore -> Tempo; visually verified clean with zero personal data or secrets).

## 7. Sign-in Verification

### Step 7a — Development sign-in (`--github-stand-in`, status codes only)

Executed against `http://localhost:18081` with locally generated PKCE (`S256`) verifier/challenge and per-run in-memory POSIX `Parameters__web_client_secret` (no secrets or tokens recorded):

| Step | Request | Observed status / checks |
|---|---|---|
| Discovery | `GET /v1/.well-known/openid-configuration` | `HTTP 200` |
| Authorize | `GET /v1/connect/authorize` (`client_id=ariadnev-feed-web`, `scope=openid profile offline_access api`, `code_challenge_method=S256`) | `HTTP 302` to `github-stand-in` |
| Upstream | `GET <github-stand-in>/login/oauth/authorize` | `HTTP 302` to `/v1/connect/github/callback` |
| Callback | `GET /v1/connect/github/callback` | `HTTP 302` to `/v1/connect/authorize?...`; sets `__Host-ariadnev-signin` (`path=/; secure; samesite=lax; httponly`, session cookie) |
| Resume | `GET /v1/connect/authorize` (with `__Host-ariadnev-signin`) | `HTTP 302` to `http://localhost:3000/auth/callback?code=...&state=...` |
| Token | `POST /v1/connect/token` (`grant_type=authorization_code`, `client_secret_basic`, `code_verifier`) | `HTTP 200` |
| Current user | `GET /v1/me` (`Authorization: Bearer`, `Accept: application/prs.hal-forms+json`) | `HTTP 200` (`Cache-Control: private, no-store`, `Vary` present, no `ETag`; `githubLogin=ariadnev-dev`) |
| Refresh | `POST /v1/connect/token` (`grant_type=refresh_token`) | `HTTP 200` (refresh token rotated) |
| Revoke | `POST /v1/connect/revoke` (`token_type_hint=refresh_token`) | `HTTP 200` |
| End session | `GET /v1/connect/endsession` (`id_token_hint`, `post_logout_redirect_uri=http://localhost:3000/`, with `__Host-ariadnev-signin`) | `HTTP 302` to `http://localhost:3000/`; clears `__Host-ariadnev-signin` when cookie `sub` matches `id_token_hint` `sub` |

### Step 7b — Real GitHub OAuth sign-in

- **Status**: **pending the owner (Owner Prerequisites 1 & 3)** (GitHub OAuth App secrets and one real GitHub sign-in).
- `ak secrets list --json` confirms `GITHUB_OAUTH_CLIENT_ID` and `GITHUB_OAUTH_CLIENT_SECRET` are not yet present in the vault.

## 8. Load Test (`k6 run load/smoke.js`)

Executed with unmodified thresholds (`checks: rate==1`, `http_req_failed: rate==0`, `http_req_duration: p(95)<100`) against `http://localhost:18081`:

- **Iterations**: `1901` (`94.558043/s`, `10 VUs` for `20s`)
- **HTTP requests**: `3802` (`189.116086/s`)
- **`checks`**: `100.00%` (`7604/7604` — `root returns HTTP 200`, `root advertises its self link`, `feed items returns HTTP 200`, `feed items advertises its self link`) — threshold `rate==1` **PASS**
- **`http_req_failed`**: `0.00%` (`0/3802`) — threshold `rate==0` **PASS**
- **`http_req_duration`**: `avg=2.23ms`, `min=179µs`, `med=1.72ms`, `p(90)=3.96ms`, `p(95)=5.05ms`, `max=31.73ms` — threshold `p(95)<100` **PASS**

## 9. AppHost Shutdown and Cleanup

- Ran `aspire stop --apphost src/AriadnevFeed.AppHost/AriadnevFeed.AppHost.csproj --non-interactive` and `dotnet build-server shutdown`.
- Verified `lsof -i :18081` empty, `pgrep -ax aspire` empty, `pgrep -ax chrome-headless-shell` empty, and zero backend/AppHost containers left in `docker ps` (unrelated frontend container `p28-linux` left untouched). Released port-18081 lock with orchestrator `t188`.

## 10. Renovate Verification

Re-checked all four repositories via `gh issue list` and `gh pr list` at `2026-11-23T14:25:36Z` (`21:25 +07`):

- `bavanchun/ariadnev-feed`: `0` Dependency Dashboard issues, `0` `renovate/configure` onboarding PRs (`#26` `chore/renovate` merged).
- `bavanchun/ariadnev-feed-backend`: `0` Dependency Dashboard issues, `0` `renovate/configure` onboarding PRs (`#16` `chore/renovate` merged).
- `bavanchun/ariadnev-feed-frontend`: `0` Dependency Dashboard issues, `0` `renovate/configure` onboarding PRs.
- `bavanchun/ariadnev-feed-infra`: `0` Dependency Dashboard issues, `0` `renovate/configure` onboarding PRs (`#9` `chore/renovate` merged).
- **Status**: **pending (Mend queue)** (owner installed Renovate app for All repositories around `19:0x +07`; Mend queue has not yet opened Dependency Dashboards across the 4 repos).

## 11. Workspace Doctor and Conformance

Ran from `/Users/vchun/Codes/My-projects/AriadnevFeed` (with all four sibling checkouts fast-forwarded to `origin/develop`, including `backend` at `ae9ce24c` restored):

- **`bash scripts/doctor.sh`** (with `backend/.local/aspire`, `fnm` Node `24.22.3`, and `mise` pnpm `12.21.0` on `PATH`): **13/13 checks returned `0` (PASS)** across all four repositories (`git 2.56.0`, `gh 2.102.0`, `docker 29.8.1`, `yq 4.54.3`, `lefthook 2.2.2`, `gitleaks 8.30.1`, `dotnet 10.0.401`, `aspire 17.0.0`, `k6 2.4.0`, `oasdiff 1.39.0`, `node 24.22.3`, `pnpm 12.21.0`, `tofu 1.13.9`).
- **`bash scripts/check-conformance.sh`**:
  - `bavanchun/ariadnev-feed` (workspace): **PASS** on all applicable checks (`CORE-15`, `CORE-16`, `DOC-01`, `CORE-03`, `CORE-02`, `CORE-04`, `CORE-07`, `CORE-06`).
  - `bavanchun/ariadnev-feed-infra`: **PASS** on all applicable checks (`CORE-15`, `CORE-16`, `DOC-01`, `CORE-03`, `CORE-02`, `CORE-04`, `CORE-07`, `CORE-06`).
  - `bavanchun/ariadnev-feed-backend`: **PASS** on `CORE-15`, `CORE-16`, `DOC-01`, `CORE-03`, `CORE-02`, `CORE-04`, `CORE-07`, `CORE-01` (Denied packages), `CORE-06`. `API-09` reports expected drift (`Frontend OpenAPI bytes differ from backend origin/develop`) because backend PRs #25 (`e8e7f42b`) and #26 (`ae9ce24c`) merged first and frontend Phase 19 has not yet run `pnpm api:sync`.
  - `bavanchun/ariadnev-feed-frontend`: **PASS** on `CORE-15`, `CORE-16`, `DOC-01`, `CORE-03`, `CORE-02`, `CORE-04`, `CORE-07`, `CORE-06`. `API-09` is expected pending FE Phase 19 `pnpm api:sync`; `CORE-01` reflects un-reinstalled sibling `frontend/node_modules` after fast-forward (left untouched as FE-owned).
