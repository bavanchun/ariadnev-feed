---
phase: 3
title: "Phase 3: Split public and internal health checks"
status: complete
priority: P1
effort: 0.75d
dependencies: []
group: A
repo: backend
branch: bugfix/cheap-public-health-endpoint
pr_title: "fix(health): keep dependency checks off the public health route"
---

# Phase 3: Split public and internal health checks

## Overview

Fix backend issue #10: the public `/v1/health` runs every dependency check without authentication, and the RabbitMQ check opens a new AMQP connection per request. After this phase the public route is a cheap liveness answer, dependency checks run only on an internal management listener, and the broker check reuses one long-lived connection. The phase also registers the project's own telemetry sources and meters in ServiceDefaults, which phase 1 and later phases depend on.

## Context

- Read: `AGENTS.md`, `.policy/core.md`, workspace `docs/rules/{observability,security,backend-architecture}.md` (OBS-03).
- Issue: `gh issue view 10 -R bavanchun/ariadnev-feed-backend`.
- Current code: `src/AriadnevFeed.ServiceDefaults/ServiceDefaultsExtensions.cs` (`MapHealthEndpoints` maps `/v1/health` with all checks and `/v1/alive` with none), `src/AriadnevFeed.Infrastructure/Platform/{RabbitMqHealth,PostgresHealth,ValkeyHealth,PlatformReadiness,PlatformServices}.cs`, `src/AriadnevFeed.Api/Program.cs`, `src/AriadnevFeed.Ingestion/IngestionHost.cs` (already binds an HTTP/1 health port on loopback), `src/AriadnevFeed.AppHost/Program.cs` (`WithHttpHealthCheck("/v1/health", ...)` on both hosts), `tests/AriadnevFeed.Api.IntegrationTests/ApiHealthTests.cs`, README "Run locally" (curls `/v1/health`).
- `PlatformReadiness` (used by the gRPC `GetStatus`) runs all health checks; it must keep working.

## Skills

`ak-cook`, `ak-worktree`, `ak-docs-seeker` (ASP.NET Core health checks `RequireHost`, Kestrel multiple listeners, Aspire `WithHttpHealthCheck` endpoint selection, RabbitMQ.Client connection reuse), `ak-security`, `ak-test`, `ak-code-review`.

## Requirements

1. **Public liveness.** `GET /v1/health` on the public listener returns `200` with `Healthy` text when the process serves requests; it runs no dependency check (tag predicate `live`). Keep `/v1/alive` as an alias of the same liveness check so nothing that already calls it breaks; both excluded from OpenAPI.
2. **Internal readiness.** `GET /v1/health/ready` runs every check tagged `ready` (postgres, valkey, rabbitmq) and is reachable only on the management listener. The API gets a management listener bound to a configurable port (`ManagementPort`) that the AppHost sets; the readiness route uses `RequireHost("*:{ManagementPort}")`. The Ingestion host already has a loopback HTTP listener (`HealthPort`); map readiness there. Without a configured management port (tests, design-time), readiness is not mapped on the public listener.
3. **Response.** Readiness writes a JSON body with overall status and per-check status only; no exception messages, connection strings or hostnames (SEC, OBS-02).
4. **Shared broker connection.** Add a singleton `BrokerConnection` that lazily creates one `IConnection` with automatic recovery and exposes `IsOpen`; `RabbitMqHealth` reads it instead of handshaking. Dispose on shutdown. The outbox publisher and consumer keep their own connections (phase 1 owns them).
5. **Cache.** Readiness results are cached for 5 seconds (`HealthCheckOptions` with a small cached-result wrapper or `IHealthCheckPublisher` snapshot) so a burst of probe calls cannot fan out to PostgreSQL and Valkey.
6. **AppHost.** Both hosts' `WithHttpHealthCheck` target `/v1/health/ready` on the management endpoint (`management` for the API, `http` for Ingestion). The API endpoint for management is added with `WithHttpEndpoint(name: "management", env: "ManagementPort")`.
7. **Telemetry registration.** In `AddServiceDefaults`, add `.AddSource("AriadnevFeed.*")` to tracing and `.AddMeter("AriadnevFeed.*")` to metrics so module telemetry from phases 1, 5, 6 and 7 is exported without further ServiceDefaults edits.
8. `PlatformReadiness` runs only `ready`-tagged checks.

## Files owned

- `src/AriadnevFeed.ServiceDefaults/ServiceDefaultsExtensions.cs` (and a new `HealthEndpoints.cs` beside it if clearer)
- `src/AriadnevFeed.Infrastructure/Platform/{RabbitMqHealth,PostgresHealth,ValkeyHealth,PlatformReadiness,PlatformServices}.cs`, new `BrokerConnection.cs`
- `src/AriadnevFeed.Api/Program.cs` (health mapping and management listener only)
- `src/AriadnevFeed.Ingestion/IngestionHost.cs` (readiness mapping on the health port)
- `src/AriadnevFeed.AppHost/Program.cs`
- `tests/AriadnevFeed.Api.IntegrationTests/ApiHealthTests.cs`; Ingestion health assertions in a new `tests/AriadnevFeed.Ingestion.IntegrationTests/HealthTests.cs`
- README "Run locally" and its Vietnamese copy

## Implementation steps

1. Worktree and branch `bugfix/cheap-public-health-endpoint`.
2. Reproduce #10 with a test: count broker connections (RabbitMQ management API `GET /api/connections` on the test container) before and after 20 calls to `/v1/health`; today it grows. Keep this test; it must pass after the fix with no growth.
3. Implement tags, mappings, management listener, `BrokerConnection`, caching.
4. Update the AppHost; run `aspire run` and confirm both hosts become healthy in the dashboard.
5. Update README "Run locally": public liveness URL, readiness URL on the management port (`aspire` dashboard shows it), and why dependency checks are internal.
6. Validation, `ak-security` review of what the public route exposes, `ak-code-review`, hand over.

## Tests

| Test | Proves |
|---|---|
| Public `/v1/health` returns 200 while PostgreSQL is stopped (stop the container in the test) | Liveness does not depend on dependencies |
| `/v1/health/ready` on the public port returns 404 | Readiness is not public |
| `/v1/health/ready` on the management port returns 200 when all dependencies run, 503 when PostgreSQL is stopped, and the body has no exception text | Readiness works and leaks nothing |
| 20 readiness calls create no new broker connections | Issue #10 acceptance |
| Ingestion readiness on its health port | Same contract for the worker |
| gRPC `GetStatus` still returns ready | `PlatformReadiness` unchanged in meaning |

Tests that stop a container use a dedicated fixture instance, not the shared class fixture.

## Roles and hand-off

- Worker: started by the Gemini orchestrator (`agy`). Read `plan.md` sections "Execution roles" and "Coordination rules" first. Leave every change uncommitted on `bugfix/cheap-public-health-endpoint`; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens the PR titled `fix(health): keep dependency checks off the public health route` into `develop`, waits for CI and squash-merges.
- End with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the list of changed files and the PR body draft.

## Validation

```bash
cd backend
dotnet restore AriadnevFeed.slnx --locked-mode
dotnet build AriadnevFeed.slnx --no-restore -warnaserror
dotnet format AriadnevFeed.slnx --no-restore --verify-no-changes
dotnet test --project tests/AriadnevFeed.Api.IntegrationTests
dotnet test --project tests/AriadnevFeed.Ingestion.IntegrationTests
dotnet test --project tests/AriadnevFeed.ArchitectureTests
git diff --exit-code -- api/openapi/v1.json
aspire run --apphost src/AriadnevFeed.AppHost/AriadnevFeed.AppHost.csproj   # both hosts reach Healthy; stop with Ctrl+C
curl --fail http://localhost:18081/v1/health
k6 run load/smoke.js
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
```

Done (CORE-12): green locally and in CI, README updated in both languages, PR body `Fixes #10`. Stop the AppHost you started (process rules).

## Risks

| Risk | Mitigation |
|---|---|
| `RequireHost` with a port is bypassable through a forged `Host` header when the management port is also reachable publicly | The management listener binds to the container network or loopback only; document that production must not publish it (Stage 9); readiness leaks nothing even if reached |
| Aspire health probe needs a named endpoint | Verified in step 4 |

## Rollback

Revert the squash commit. No data change.
