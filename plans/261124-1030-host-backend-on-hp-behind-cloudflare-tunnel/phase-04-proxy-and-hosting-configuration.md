---
phase: 4
title: "Phase 4: Proxy and hosting configuration"
status: completed
priority: P1
effort: 0.75d
dependencies: [1]
repo: backend
branch: feature/trusted-proxy-and-container-hosting
pr_title: "feat(hosting): trust the tunnel proxy and run the hosts in containers"
---

# Phase 4: Proxy and hosting configuration

## Overview

Make both hosts run as containers behind cloudflared in the `Production` environment, with four changes. Forwarded headers are trusted from one configured proxy address, so OpenIddict sees `https`. The Ingestion gRPC bind address becomes configurable. An in-container health probe mode works on chiseled images, which have no shell or curl. Host filtering is proven to accept the public hostname and the probe. Development and the AppHost behave as today.

## Context

- Read: `AGENTS.md`, `.policy/core.md`, workspace `docs/rules/{backend-architecture,security,observability,testing}.md`, ADR 0027, backend README ("Run locally", "Sign-in").
- Code: `src/AriadnevFeed.Api/Program.cs` (pipeline; management listener; `ManagementHost` default `127.0.0.1`), `src/AriadnevFeed.Api/Identity/IdentityServiceExtensions.cs` (OpenIddict transport security disabled only in Development), `src/AriadnevFeed.Ingestion/IngestionHost.cs` (gRPC and health listeners on loopback when `GrpcPort` is set), `src/AriadnevFeed.ServiceDefaults/{ServiceDefaultsExtensions,HealthEndpoints}.cs` (readiness requires the management port in the Host header).
- cloudflared sends `X-Forwarded-For` (Cloudflare appends the client last) and `X-Forwarded-Proto: https`. .NET 10 uses `KnownIPNetworks` (`System.Net.IPNetwork`). There is a .NET 10 RC report of the scheme staying `http` after the switch, so test the scheme end to end.
- Production values (phase 8): trusted proxy `172.30.250.10/32`, `AllowedHosts=feed-api.ariadnev.com;localhost`, probe URL `http://localhost:8081/v1/health/ready` for the API and `http://localhost:18082/v1/health/ready` for Ingestion.

## Skills

`ak-cook`, `ak-worktree`, `ak-docs-seeker` (ForwardedHeadersOptions in ASP.NET Core 10, OpenIddict transport security, host filtering), `ak-security`, `ak-test`, `ak-code-review`.

## Requirements

1. **Trusted forwarded headers.** New setting `Hosting:TrustedProxyNetworks` (a list of CIDR strings; production uses one `/32`). When it is non-empty, the API calls `UseForwardedHeaders` first in the pipeline, before exception handling and authentication, with:
   - `XForwardedFor | XForwardedProto`;
   - `ForwardLimit = 1`;
   - `KnownProxies` and `KnownIPNetworks` cleared, then only the configured networks added.

   Invalid CIDR fails start-up with a clear message. When the setting is empty, nothing changes. `X-Forwarded-Host` is never trusted.
2. **Ingestion bind address.** New setting `GrpcListenAddress` (an IP address, default loopback) for the gRPC listener only. The HTTP health listener stays on loopback.
3. **Health probe mode.** Both hosts accept `--health-probe <url>` as the first argument. The process sends one `GET` with a 3-second timeout and exits:
   - `0` on `200`;
   - `1` on any other answer or a timeout;
   - `2` for a URL that is not `http://localhost:<port>/…` or `http://127.0.0.1:<port>/…`.

   It runs before the host is built and logs no configuration. It lives in `ServiceDefaults`. Production uses the `localhost` form, because the API's host filtering allows `localhost` and the readiness endpoint requires the management port in the Host header.
4. **Host filtering** uses the built-in `AllowedHosts` (no new code). Tests prove the behaviour described below.
5. README "Run locally" (a paragraph on the probe) and a new section "Production configuration" listing the new keys of this phase (names only), with the Vietnamese copy.

## Files owned (backend)

`src/AriadnevFeed.Api/Program.cs` (forwarded headers and probe dispatch only), new `src/AriadnevFeed.Api/Hosting/ForwardedHeadersSetup.cs`, `src/AriadnevFeed.Ingestion/{IngestionHost,Program}.cs`, `src/AriadnevFeed.ServiceDefaults/**` (the probe only), new `tests/AriadnevFeed.Api.IntegrationTests/Hosting/**`, new `tests/AriadnevFeed.Ingestion.IntegrationTests/Hosting/**`, README sections named above and `docs/vi/_root/README.md`.

## Tests

| Test (Production factory, Testcontainers dependencies) | Proves |
|---|---|
| A request from the trusted address with `X-Forwarded-Proto: https` makes discovery report `issuer` and endpoints as `https://…/v1/…`, and `/v1/connect/authorize` passes OpenIddict's HTTPS check | OpenIddict works behind the tunnel |
| The same headers from another address leave the scheme `http`, and OpenIddict rejects the connect endpoint | Forged headers are ignored |
| `X-Forwarded-For: <spoofed>, <client>` from the trusted address makes `RemoteIpAddress` equal `<client>` | Right-most single hop |
| A Host outside `AllowedHosts` gets `400`; `localhost:<management port>` reaches readiness | Host filtering and the probe agree |
| `--health-probe` returns 0, 1 or 2 as specified | Probe |
| Ingestion with `GrpcListenAddress=0.0.0.0` serves gRPC on a non-loopback address while health stays on loopback | Bind address |

## Implementation steps

1. Worktree, branch `feature/trusted-proxy-and-container-hosting`.
2. Write the failing tests first, then implement requirements 1–3.
3. Run the AppHost once in stand-in mode with a throwaway secret, as in the smoke, to prove Development is unchanged. Stop it and clean `~/.aspire` run folders as the README describes.
4. README and translation, `ak-security` (what a forged header can change), `ak-code-review`, hand-off.

## Roles and hand-off

The worker leaves changes uncommitted. HP-BE-Git opens the PR into backend `develop`, waits for CI and squash-merges. End with the status block, validation output, changed files and the PR body draft. Stop every container started.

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
bash .policy/check-docs-parity.sh .
lefthook run pre-commit
```

## Risks

| Risk | Mitigation |
|---|---|
| The forwarded scheme does not reach OpenIddict | First test row, including the authorize endpoint |
| The probe hides a dependency failure | It calls readiness, not liveness |

## Rollback

Revert the squash commit. No data change.
