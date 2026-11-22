# .NET backend stack: current-state verification (2026-11-22)

## Summary

- .NET 11 went GA on 2026-11-10 (STS). .NET 10 is the LTS. Both end support on 2028-11-14, and .NET 8 and 9 are already out of support. Recommended target: `net10.0`, because the installed SDK is 10.0.401 and several libraries have no stable build for the 11 band yet.
- The target framework decides the package band. EF Core 11, the Npgsql EF provider 11, and `Microsoft.AspNetCore.OpenApi` 11 target `net11.0` only. On `net10.0`, pin the 10.0.x band (10.0.15 for Microsoft packages, 10.0.4 for Npgsql).
- Aspire is now 17.0.0 (2026-11-18). It deprecates `Aspire.AppHost.Sdk` and `AddProject<T>` in favour of a plain `Microsoft.NET.Sdk` AppHost with `AddDotnetProject(name, path)`, and C# AppHosts now require the Aspire CLI, which is not installed on this machine.
- OpenIddict 7.9.0 (Apache-2.0) does not support Dynamic Client Registration or Client ID Metadata Documents. The MCP spec (2026-07-28) prefers CIMD and deprecates DCR, so remote MCP clients need a hand-written registration layer or pre-registered clients.
- OpenAPI 3.2 is emitted only from .NET 11. On .NET 10 the generator emits 3.1 (default) or 3.0.
- No established HAL-FORMS library exists for .NET, so it must be hand-written.
- MassTransit 9, MediatR 13+, AutoMapper 15+, and FluentAssertions 8 are commercial or non-permissive. `SonarAnalyzer.CSharp` is source-available (SSALv1), not open source.
- Licence flags against the HARD RULE for infrastructure and tools: Grafana, Loki, Tempo, and k6 are AGPL-3.0; RabbitMQ server is MPL-2.0; Redis 8 is RSALv2/SSPLv1/AGPLv3. Valkey (BSD-3-Clause) is the safe cache server.

Legend: **V** = VERIFIED against a live source today; **U** = UNVERIFIED (from memory). Sources: `[N]` = NuGet v3 API (`api.nuget.org` flat container, registration, and catalog entries for version, publish date, licence, and target frameworks); `[GH]` = GitHub REST API (repository licence, releases, issues, LICENSE file); `[DH]` = Docker Hub tags API.

## 1. .NET versions and target framework

| Item | Current version | Licence | Release date | Source | |
|---|---|---|---|---|---|
| .NET 11 (STS) | 11.0.0, SDK 11.0.100 | MIT | GA 2026-11-10; support ends 2028-11-14 | https://dotnet.microsoft.com/en-us/platform/support/policy/dotnet-core | V |
| .NET 10 (LTS) | 10.0.15, SDK 10.0.404 | MIT | GA 2025-11-11; support ends 2028-11-14 | same page; `releases-index.json` | V |
| .NET 9 (STS), .NET 8 (LTS) | 9.0.23, 8.0.34 | MIT | Both out of support since 2026-11-10 | same page | V |
| Support policy | LTS 3 years, STS 2 years | n/a | n/a | same page | V |
| Local SDK | 10.0.401 only | n/a | checked with `dotnet --list-sdks` | local | V |

Recommendation: target `net10.0`. It is the LTS, it matches the installed SDK, and every library in this report has a stable build for it. .NET 11 has the same end-of-support date, so it buys OpenAPI 3.2 and EF Core 11 but not a longer runway. Plan the move to .NET 12 LTS (expected November 2027, U) inside the 12-month overlap.

## 2. Aspire

| Item | Current version | Licence | Release date | Source | |
|---|---|---|---|---|---|
| Aspire (repo `microsoft/aspire`) | 17.0.0; previous line 13.6.5 | MIT | 2026-11-18 (NuGet); what's-new page says 2026-11-17 | https://aspire.dev/whats-new/aspire-17/ ; [N] ; [GH] | V |
| `Aspire.Hosting.AppHost`, `Aspire.Hosting.Dotnet` | 17.0.0 (TFMs net10.0, net11.0) | MIT | 2026-11-18 | [N] | V |
| `Aspire.AppHost.Sdk` | 17.0.0, deprecated (warning ASPIRE012) | MIT | 2026-11-18 | what's-new page | V |
| `Aspire.Hosting.PostgreSQL` / `.Redis` / `.Valkey` / `.RabbitMQ` | 17.0.0 | MIT | 2026-11-18 | [N] | V |
| `Aspire.Hosting.Testing` | 17.0.0 | MIT | 2026-11-18 | [N] | V |
| `Aspire.Npgsql`, `Aspire.StackExchange.Redis`, `Aspire.RabbitMQ.Client` | 17.0.0 | MIT | 2026-11-18 | [N] | V |
| `Aspire.Npgsql.EntityFrameworkCore.PostgreSQL` | stable 13.6.5; 17.0.0-preview.1 only | MIT | 2026-11-10 / 2026-11-18 | [N] | V |
| `CommunityToolkit.Aspire.Hosting.OpenTelemetryCollector` | 17.0.0 | MIT (U) | n/a | NuGet search API; aspire.dev docs via Context7 | V |
| `grafana/otel-lgtm` image | 0.41.1 | Apache-2.0 repo; bundles AGPL-3.0 Grafana, Loki, Tempo | 2026-11-20 | [DH] ; [GH] | V |
| Aspire CLI | not installed locally; install script `https://aspire.dev/install.sh` | MIT | n/a | what's-new page; `which aspire` | V |

How an AppHost is defined in 17.0 (V, what's-new page and aspire.dev docs): the project uses `Sdk="Microsoft.NET.Sdk"` with `PackageReference` items for `Aspire.Hosting.AppHost` and `Aspire.Hosting.Dotnet`, and services are registered by path:

```csharp
var api = builder.AddDotnetProject("api", "../Api/Api.csproj");
```

`AddProject<T>` and `Aspire.AppHost.Sdk` still work but are deprecated. C# AppHosts require the Aspire CLI bundle (ASPIRE013), and the minimum supported .NET is 10. Hosting calls remain `AddPostgres(...).AddDatabase(...)`, `AddRedis` or `AddValkey`, `AddRabbitMQ`, with `WithReference` and `WaitFor` (V for the docs sample, which still shows the older `AddProject` form).

ServiceDefaults (V, aspire.dev): `AddServiceDefaults()` configures OpenTelemetry, default health checks, service discovery, and the standard HTTP resilience handler; `MapDefaultEndpoints()` maps health endpoints. New templates reference OpenTelemetry 1.18, while 1.21.0 is current. OTLP export switches on when `OTEL_EXPORTER_OTLP_ENDPOINT` is set.

Grafana stack (V that no first-party Grafana integration appeared in NuGet search; U for the exact wiring): run `grafana/otel-lgtm` with `builder.AddContainer(...)` exposing OTLP ports 4317/4318 and the Grafana port, then either point services at it with `OTEL_EXPORTER_OTLP_ENDPOINT` or add the Community Toolkit Collector (`AddOpenTelemetryCollector` plus `WithAppForwarding`) to fan out to both the Aspire dashboard and LGTM.

Testing (V for the docs sample): `DistributedApplicationTestingBuilder.CreateAsync<Projects.X_AppHost>()`, then `BuildAsync`, `StartAsync`, `app.CreateHttpClient("name")`, and `ResourceNotifications.WaitForResourceHealthyAsync`.

Recommendation: adopt Aspire 17.0.0 with the new `Microsoft.NET.Sdk` AppHost shape from day one, and add installing the Aspire CLI as an explicit setup step. Use the single otel-lgtm container locally and keep Aspire out of production paths.

## 3. OpenIddict

| Item | Current version | Licence | Release date | Source | |
|---|---|---|---|---|---|
| `OpenIddict`, `OpenIddict.AspNetCore`, `OpenIddict.EntityFrameworkCore` | 7.9.0 stable (TFMs include net10.0, net11.0); 8.0.0-preview.6 | Apache-2.0 | 2026-11-14 | [N] ; https://github.com/openiddict/openiddict-core/releases | V |
| Security fixes | 7.9.0 and 7.8.0 carry advisories (GHSA-cxgj-hwwh-855g) | n/a | 2026-11 | releases page | V |
| PKCE | Supported; per client via `Requirements.Features.ProofKeyForCodeExchange` | n/a | n/a | OpenIddict docs via Context7 | V |
| RFC 8414 metadata | Supported; customisable with `HandleConfigurationRequestContext` | n/a | n/a | OpenIddict docs via Context7 | V |
| RFC 8707 `resource` parameter | Supported since 7.0 through `options.RegisterResources(...)`; database-backed resources arrive in 8.0 preview | n/a | n/a | 6.0-to-7.0 migration guide; releases page | V |
| PAR, device flow, token exchange | Supported | n/a | n/a | README and docs | V |
| RFC 7591/7592 Dynamic Client Registration | NOT supported; issue #2404 open, maintainer is "considering" it | n/a | opened 2025-12-08 | https://github.com/openiddict/openiddict-core/issues/2404 | V |
| Client ID Metadata Documents (CIMD) | NOT supported; issue #2552 open, deferred until the draft matures | n/a | opened 2026-09-24 | https://github.com/openiddict/openiddict-core/issues/2552 | V |
| RFC 9728 protected resource metadata | Not an authorization-server feature; served by the MCP SDK on the resource server | n/a | n/a | MCP C# SDK source via Context7 | V |
| RFC 9207 `iss` response parameter | Believed supported | n/a | n/a | memory | U |
| Turnkey login/consent UI | NOT provided; the authorization endpoint logic is application code | n/a | n/a | README | V |

Integration with Identity and EF Core (V for the EF Core calls): call `options.UseOpenIddict()` inside `AddDbContext`, then `AddOpenIddict().AddCore(o => o.UseEntityFrameworkCore().UseDbContext<AppDbContext>())`, `AddServer(...)`, and `AddValidation(...)`. ASP.NET Core Identity supplies users and sign-in; the same `DbContext` can hold both sets of tables (U). OpenIddict 8.0 replaces the Quartz pruning job with a built-in `BackgroundService` (V); on 7.x pruning uses `OpenIddict.Quartz` 7.9.0.

What a remote MCP server needs (V, https://modelcontextprotocol.io/specification/2026-07-28/basic/authorization): OAuth 2.1 with PKCE (MUST), RFC 8414 or OIDC discovery (MUST), RFC 9728 on the MCP server (MUST), `resource` parameter sent by clients (MUST), CIMD (SHOULD), DCR (MAY, deprecated), pre-registration as the third option, `iss` in responses (SHOULD).

Recommendation: use OpenIddict 7.9.0. Hand-write a thin RFC 7591 registration endpoint on `IOpenIddictApplicationManager` and advertise `registration_endpoint` in the metadata document, restricted to public clients with PKCE and an allow-list of redirect URI patterns. Treat CIMD as a later addition because it involves the server fetching client-supplied URLs.

## 4. OpenAPI in ASP.NET Core

| Item | Current version | Licence | Release date | Source | |
|---|---|---|---|---|---|
| `Microsoft.AspNetCore.OpenApi` | 10.0.15 (net10.0; depends on `Microsoft.OpenApi` 2.13.x); 11.0.0 (net11.0; `Microsoft.OpenApi` 3.11.x) | MIT | 2026-11-10 | [N] | V |
| Spec versions emitted | .NET 10: 3.0 and 3.1, default 3.1. .NET 11: adds 3.2, default 3.2 | n/a | n/a | https://learn.microsoft.com/en-us/aspnet/core/fundamentals/openapi/aspnetcore-openapi?view=aspnetcore-11.0 | V |
| `Microsoft.Extensions.ApiDescription.Server` (build-time generation) | 10.0.15 / 11.0.0 | MIT | 2026-11-10 | [N] ; same Learn page | V |
| `Scalar.AspNetCore` | 3.1.1 (net10.0, net11.0) | MIT | 2026-11-20 | [N] ; [GH] `scalar/scalar` | V |
| `Swashbuckle.AspNetCore` | 11.0.1, actively maintained | MIT | 2026-11-12 | [N] ; [GH] | V |
| `NSwag.AspNetCore` | 14.8.0, actively maintained | MIT | 2026-11-11 | [N] ; [GH] | V |

Build-time generation (V): add `Microsoft.Extensions.ApiDescription.Server`, set `<OpenApiDocumentsDirectory>`, and pass options such as `--openapi-version OpenApi3_1` and `--file-name` through `<OpenApiGenerateDocumentsOptions>`. The build launches the app entry point with a mock server, so startup code that needs live infrastructure must be guarded. YAML is available from the runtime endpoint but not from build-time generation.

Recommendation: use the built-in generator with OpenAPI 3.1 on `net10.0` and Scalar as the UI. Swashbuckle and NSwag are healthy but unnecessary here. If OpenAPI 3.2 is a hard requirement, that alone forces `net11.0`.

## 5. HAL-FORMS and hypermedia

| Item | Current version | Licence | Release date | Source | |
|---|---|---|---|---|---|
| `Cairn.AspNetCore`, `Cairn.OpenApi` | 0.11.0, pre-1.0, about 3,500 downloads | MIT | 2026-07-14 | [N] and NuGet search API | V |
| `Hateoas.Hal`, `Hateoas.AspNetCore.OpenApi` | 2.2.0, under 1,000 downloads | MIT | 2026-11-02 | [N] | V |
| `pawd.CoreLibrary.HalForms` | 1.0.40, about 6,200 downloads | not declared | 2025-05-30 | [N] | V |
| `Hallo.AspNetCore` (HAL only) | 3.0.2, stale | MIT | 2021-10-27 | [N] | V |
| `RiskFirst.Hateoas`, `Halcyon` | 3.1.1, 2.5.1, stale | MIT (U) | 2019, 2017 | [N] | V |

Recommendation: hand-write a thin layer. No package has meaningful adoption, and the only HAL-FORMS-specific one has no declared licence. The layer needs resource envelope types (`_links`, `_embedded`, `_templates`), `System.Text.Json` converters, content negotiation for `application/prs.hal-forms+json` and `application/hal+json`, and a link builder over `LinkGenerator` (U, design guidance).

Describing it in OpenAPI (U, design guidance): declare the vendor media types on each response, model `_links` as a map of a shared `Link` schema and `_templates` as a map of a shared `Template` schema through a schema transformer, and state in the description that affordances are runtime-dependent. OpenAPI cannot express state-dependent links, so the contract test should check envelope shape, not link presence.

## 6. Data access

| Item | Current version | Licence | Release date | Source | |
|---|---|---|---|---|---|
| `Microsoft.EntityFrameworkCore` | 10.0.15 (net10.0); 11.0.0 (net11.0 only) | MIT | 2026-11-10 | [N] ; https://learn.microsoft.com/en-us/ef/core/what-is-new/ef-core-11.0/whatsnew | V |
| `Npgsql.EntityFrameworkCore.PostgreSQL` | 10.0.4 (net10.0); 11.0.0 (net11.0 only) | PostgreSQL licence (permissive) | 2026-11-20 | [N] | V |
| `Npgsql` | 10.0.4; 11.0.0 (targets net10.0) | PostgreSQL licence | 2026-11-20 | [N] | V |
| UUID v7, client side | Npgsql EF provider generates v7 for GUID keys by default since 9.0 | n/a | n/a | https://www.npgsql.org/efcore/modeling/generated-properties.html | V |
| `Guid.CreateVersion7()` | In the BCL since .NET 9 | MIT | n/a | memory | U |
| UUID v7, server side | `uuidv7()` built in from PostgreSQL 18; earlier versions need an extension | PostgreSQL licence | n/a | same Npgsql page; https://www.postgresql.org/docs/current/functions-uuid.html | V |
| PostgreSQL | 19 is "current" in the docs; images 19.0 and 18.7 | PostgreSQL licence | image tags 2026-11-20 / 2026-11-21 | postgresql.org docs ; [DH] | V |
| `Pgvector`, `Pgvector.EntityFrameworkCore` | 0.3.2, 0.3.0 (requires Npgsql EF 9.0.1 or later) | MIT | 2025-05-20, 2025-12-21 | [N] | V |
| pgvector extension image | 0.8.7 for pg13 to pg19 | PostgreSQL licence (U) | 2026-11-12 | [DH] | V |
| Table partitioning in migrations | No first-class support: `npgsql/efcore.pg#1035` open since 2019, `dotnet/efcore#33505` in Backlog; not in EF Core 11 | n/a | n/a | [GH] issue search; EF Core 11 what's-new | V |
| `Dapper` | 2.1.100 | Apache-2.0 | 2026-11-20 | [N] ; [GH] LICENSE | V |
| `Dapper.AOT` | 1.1.0 | Apache-2.0 | 2026-09-11 | [N] | V |

Recommendation: on `net10.0` pin EF Core 10.0.15 and Npgsql 10.0.4, generate UUID v7 keys on the client (the provider default, or `Guid.CreateVersion7()` in domain code), and add `HasDefaultValueSql("uuidv7()")` only where rows are inserted outside EF, which requires PostgreSQL 18 or later. Create partitioned tables with raw SQL in migrations, and remember that the partition key must be part of the primary key (U). Plain Dapper relies on runtime code generation and is not Native AOT friendly; `Dapper.AOT` exists for that case (U), and AOT is not needed for this project.

## 7. Messaging, mediator, and libraries that changed licence

| Library | Current version and licence | Last permissive version | Source | |
|---|---|---|---|---|
| MassTransit | 9.3.0 (2026-11-18), commercial (`massient.com/license`) | 8.5.12, Apache-2.0, 2026-10-21, still patched; no firm end date found | [N] ; https://masstransit.massient.com/introduction/v9-announcement | V |
| MediatR | 15.0.0 (2026-11-12), RPL-1.5 or commercial, licence key | 12.5.0, Apache-2.0, 2025-04-01 | [N] ; [GH] `LuckyPennySoftware/MediatR` LICENSE.md | V |
| AutoMapper | 17.0.0 (2026-11-12), RPL-1.5 or commercial | 14.0.0, MIT, 2025-02-14 | [N] ; [GH] LICENSE.md | V |
| FluentAssertions | 8.11.0 (2026-09-14), Xceed Community Licence, non-commercial use only | 7.2.2, Apache-2.0, 2026-03-16 | [N] ; [GH] LICENSE | V |
| Moq | 4.21.0 (2026-09-24), BSD-3-Clause, still free; the 2023 SponsorLink incident is history (U) | n/a | [N] ; [GH] | V |
| SonarAnalyzer.CSharp | 10.37.0, SSALv1 source-available | older LGPL-3.0 releases (U) | [GH] `SonarSource/sonar-dotnet` LICENSE.txt | V |
| Hangfire | 1.8.25, LGPL-3.0 or commercial | n/a | [GH] LICENSE.md | V |
| Lucky Penny free Community edition terms | revenue threshold and key requirement | n/a | memory | U |

| Free alternative | Current version | Licence | Release date | Source | |
|---|---|---|---|---|---|
| `WolverineFx`, `.RabbitMQ`, `.EntityFrameworkCore`, `.Postgresql` | 6.64.2 (net9.0, net10.0); 5.41.1 also maintained; 7.0.0-beta.1 | MIT | 2026-11-16 | [N] ; [GH] `JasperFx/wolverine` | V |
| `Mediator.Abstractions`, `Mediator.SourceGenerator` (martinothamar) | 3.0.2 | MIT | 2026-03-22 | [N] ; [GH] | V |
| `Riok.Mapperly` | 4.3.1; 5.0.0-next.14 | Apache-2.0 | 2025-12-22 | [N] | V |
| `Mapster` | 10.0.14 | MIT | 2026-11-02 | [N] | V |
| `Shouldly` | 4.3.0; 5.0.0-preview.2 | BSD-3-Clause | 2025-01-23 | [N] ; [GH] LICENSE | V |
| `AwesomeAssertions` | 9.6.0 | Apache-2.0 | 2026-08-20 | [N] ; [GH] | V |
| `NSubstitute` | 6.2.0 | BSD-3-Clause | 2026-08-11 | [N] ; [GH] LICENSE | V |
| `FakeItEasy` | 9.0.1 | MIT | 2026-01-24 | [N] | V |
| `RabbitMQ.Client` | 7.2.2; 7.3.0-beta.0 | Apache-2.0 OR MPL-2.0 | 2026-08-05 | [N] ; [GH] LICENSE | V |
| `FluentValidation` | 12.2.0 | Apache-2.0 | 2026-10-10 | [N] | V |
| `Polly` | 8.9.1 | BSD-3-Clause | 2026-11-07 | [N] | V |

RabbitMQ.Client 7 API style (U): fully asynchronous, with `CreateConnectionAsync`, `IChannel` in place of `IModel`, `BasicPublishAsync`, `AsyncEventingBasicConsumer`, and publisher confirms configured through channel options.

Recommendation, consistent with the HARD RULE: hand-write both thin layers.

1. In-process dispatch: `ICommandHandler<T>` and `IQueryHandler<T, R>` resolved from DI, with cross-cutting behaviour as decorators. This is roughly a hundred lines and removes the dependency class that has gone commercial most often.
2. Cross-service messaging: an outbox table written in the same EF Core transaction as the state change, a `BackgroundService` that publishes with `RabbitMQ.Client` 7.2.2 and publisher confirms, and a consumer with an inbox table for idempotency.

With two services and few message types this stays small. Wolverine (MIT) is the fallback if sagas, scheduling, or many transports become necessary, but it is a large single-vendor framework, which is the same risk profile MassTransit had. Do not start on MassTransit 8.x. Use Mapperly or manual mapping, AwesomeAssertions or Shouldly, and NSubstitute.

## 8. gRPC

| Item | Current version | Licence | Release date | Source | |
|---|---|---|---|---|---|
| `Grpc.AspNetCore` (net8.0, net9.0, net10.0) | 2.85.0 | Apache-2.0 | 2026-10-29 | [N] | V |
| `Grpc.Net.Client`, `Grpc.Net.ClientFactory` | 2.85.0 | Apache-2.0 | 2026-10-29 | [N] | V |
| `Grpc.Tools` | 2.85.0 | Apache-2.0 | 2026-10-26 | [N] | V |
| `Google.Protobuf` | 3.36.2 | BSD-3-Clause | 2026-09-17 | [N] | V |
| `Grpc.AspNetCore.HealthChecks`, `Grpc.AspNetCore.Server.Reflection` | 2.85.0 | Apache-2.0 | 2026-10-29 | [N] | V |

Conventions (U, established practice): keep `.proto` files in one contracts project that both services reference, compiled once with `<Protobuf Include="..." GrpcServices="Both" />`. Use versioned packages such as `feed.ingestion.v1` with `option csharp_namespace`, never reuse or renumber fields, and reserve removed ones. Keep generated types out of the Domain and Application layers by mapping at the edge. Health: `AddGrpcHealthChecks()` and `MapGrpcHealthChecksService()` expose `grpc.health.v1` backed by ASP.NET Core health checks. Register clients with `AddGrpcClient<T>` so Aspire service discovery and resilience apply.

Recommendation: pin 2.85.0 across all gRPC packages and use a single contracts project.

## 9. Testing

| Item | Current version | Licence | Release date | Source | |
|---|---|---|---|---|---|
| `xunit.v3` | 4.0.3; MTP v2 is the default since 4.0.0 and MTP v1 is discontinued | Apache-2.0 | 2026-11-09 (4.0.0 on 2026-08-14) | [N] ; https://xunit.net/releases/v3/4.0.0 | V |
| `xunit` (v2) | 2.9.3, maintenance mode | Apache-2.0 | 2025-01-08 | [N] ; https://xunit.net/releases/ | V |
| `xunit.runner.visualstudio`, `Microsoft.NET.Test.Sdk` | 4.0.1, 18.12.0 | Apache-2.0, MIT | 2026-10-09, 2026-11-11 | [N] | V |
| `Testcontainers`, `.PostgreSql`, `.Redis`, `.RabbitMq`, `.XunitV3` | 4.17.0 | MIT | 2026-11-16 | [N] | V |
| Testcontainers Valkey module | No official package (`Testcontainers.Valkey` does not exist) | n/a | n/a | [N] | V |
| `TngTech.ArchUnitNET`, `.xUnitV3` | 0.13.5, active | Apache-2.0 | 2026-10-26 | [N] ; [GH] | V |
| `NetArchTest.Rules` | 1.3.2, stale (repo last pushed 2024-07) | MIT | 2021-05-23 | [N] ; [GH] | V |
| `NetArchTest.eNhancedEdition` | 1.4.5, small community | MIT | 2025-06-04 | [N] ; [GH] | V |
| `Verify.XunitV3` | 33.7.2 | MIT | 2026-11-21 | [N] | V |
| `Microsoft.AspNetCore.Mvc.Testing` | 10.0.15 / 11.0.0 | MIT | 2026-11-10 | [N] | V |
| oasdiff (OpenAPI breaking-change diff) | 1.39.0 | Apache-2.0 | 2026-11-17 | [GH] | V |
| Schemathesis (API conformance fuzzing) | 4.33.4 | MIT | 2026-11-12 | [GH] | V |
| Spectral (OpenAPI lint) | active | Apache-2.0 | n/a | [GH] | V |
| k6 | 2.4.0 and 1.8.3 lines | AGPL-3.0 | 2026-11-12 | [GH] ; [DH] | V |

Recommendation: xUnit v3 4.0.3 on Microsoft Testing Platform, Testcontainers 4.17.0 for integration tests (use the Redis module with a `valkey/valkey` image, U), and ArchUnitNET for architecture rules because both NetArchTest variants are stale or tiny. For the OpenAPI contract: generate the document at build time, commit it, fail CI when it changes unexpectedly (Verify snapshot or `git diff --exit-code`), run oasdiff for breaking changes, and optionally run Schemathesis against the API in a Testcontainers-backed job. k6 is AGPL-3.0; it is a standalone tool and never linked into the product, but it does not meet a literal reading of the HARD RULE.

## 10. Solution conventions

| Item | Current state | Licence | Source | |
|---|---|---|---|---|
| `.slnx` | `dotnet new sln` creates `.slnx` by default from the .NET 10 SDK; `dotnet sln migrate` converts | n/a | https://learn.microsoft.com/en-us/dotnet/core/tools/dotnet-sln | V |
| `Microsoft.CodeAnalysis.NetAnalyzers` | 11.0.100 on NuGet; ships inside the SDK | MIT | [N] | V |
| `Meziantou.Analyzer` | 3.0.342 (2026-11-22) | MIT | [N] ; [GH] | V |
| `Roslynator.Analyzers`, `Roslynator.Formatting.Analyzers` | 5.0.1 (2026-10-04) | Apache-2.0 | [N] ; [GH] LICENSE | V |
| `SonarAnalyzer.CSharp` | 10.37.0 (2026-11-20) | SSALv1, not open source | [N] ; [GH] LICENSE.txt | V |
| `Microsoft.VisualStudio.Threading.Analyzers` | 18.12.1 | MIT | [N] | V |
| `Microsoft.CodeAnalysis.BannedApiAnalyzers` | 5.6.0 | MIT | [N] | V |
| `StyleCop.Analyzers` | 1.3.180; 1.4.26-beta | MIT | [N] | V |

Practice (U, established convention): `Directory.Build.props` with `Nullable=enable`, `TreatWarningsAsErrors=true`, `AnalysisLevel=latest-recommended`, `EnforceCodeStyleInBuild=true`, and `ImplicitUsings`; Central Package Management in `Directory.Packages.props` with transitive pinning; `.editorconfig` for severities; `global.json` pinning the 10.0.400 feature band with `rollForward: latestFeature`; `dotnet format --verify-no-changes` as a CI gate; NuGet audit and lock files. Running MTP-based tests through `dotnet test` on the .NET 10 SDK may need the test runner setting in `global.json` (U).

Recommendation: built-in analyzers plus Meziantou.Analyzer and Roslynator. Exclude SonarAnalyzer.CSharp under the HARD RULE.

## 11. Official C# MCP SDK

| Item | Current version | Licence | Release date | Source | |
|---|---|---|---|---|---|
| `ModelContextProtocol`, `.AspNetCore`, `.Core` (net8.0, net9.0, net10.0) | 2.4.0 | Apache-2.0 (project is moving from MIT) | 2026-11-07 | [N] ; [GH] LICENSE | V |
| Stability | 1.0.0 GA on 2026-02-25; 2.0.0 stable on 2026-07-28, aligned with spec 2026-07-28; interoperates with 2025-11-25 peers | n/a | n/a | https://github.com/modelcontextprotocol/csharp-sdk/releases | V |
| Streamable HTTP | `AddMcpServer().WithHttpTransport()` and `app.MapMcp()`; stateless by default in 2.x | n/a | n/a | SDK docs via Context7; releases page | V |
| Authorization | `.AddMcp(o => o.ResourceMetadata = ...)` serves RFC 9728 metadata and the `WWW-Authenticate` challenge; `.AddAuthorizationFilters()` enables per-tool authorization | n/a | n/a | SDK source and samples via Context7 | V |

Recommendation: use 2.4.0 in stateless mode. `McpAuthenticationOptions` forwards authentication to the `Bearer` scheme by default (V), so either validate OpenIddict-issued JWTs with the JWT bearer handler or point `ForwardAuthenticate` at the OpenIddict validation scheme (U). The SDK shipped two security patches in November 2026, so keep it current.

## 12. Observability

| Item | Current version | Licence | Release date | Source | |
|---|---|---|---|---|---|
| `OpenTelemetry`, `.Extensions.Hosting`, `.Exporter.OpenTelemetryProtocol` | 1.21.0 | Apache-2.0 | 2026-11-11 | [N] | V |
| `OpenTelemetry.Instrumentation.AspNetCore`, `.Http`, `.Runtime` | 1.21.0 | Apache-2.0 | 2026-11-11 | [N] | V |
| `OpenTelemetry.Instrumentation.EntityFrameworkCore` | 1.21.0-beta.2, prerelease only | Apache-2.0 | 2026-11-18 | [N] | V |
| `OpenTelemetry.Instrumentation.GrpcNetClient` | 1.21.0-beta.1, prerelease only | Apache-2.0 | 2026-11-11 | [N] | V |
| `OpenTelemetry.Instrumentation.StackExchangeRedis` | 1.21.0-beta.1, prerelease only | Apache-2.0 | 2026-11-11 | [N] | V |
| `OpenTelemetry.Exporter.Prometheus.AspNetCore` | 1.21.0-beta.1, prerelease only | Apache-2.0 | 2026-11-11 | [N] | V |
| `Npgsql.OpenTelemetry` | 10.0.4 / 11.0.0 | PostgreSQL licence | 2026-11-20 | [N] | V |
| `RabbitMQ.Client.OpenTelemetry` | 1.0.0-rc.2, prerelease only | Apache-2.0 OR MPL-2.0 | 2025-11-14 | [N] | V |
| `Serilog`, `Serilog.AspNetCore`, `Serilog.Sinks.OpenTelemetry` | 4.4.0, 11.0.0, 4.2.0 | Apache-2.0 | 2026-07-10, 2026-11-18, 2025-05-31 | [N] | V |
| Prometheus, OpenTelemetry Collector | active | Apache-2.0 | n/a | [GH] | V |
| Grafana, Loki, Tempo | active | AGPL-3.0 | n/a | [GH] | V |

Notes (U): gRPC server spans come from the ASP.NET Core instrumentation; Npgsql and `RabbitMQ.Client` 7 emit activities from built-in sources that only need registering with `AddSource`.

Recommendation: use the built-in `ILogger` with the OpenTelemetry logging provider and export traces, metrics, and logs over OTLP, which is what Aspire ServiceDefaults already set up. That avoids the prerelease Prometheus scrape exporter and keeps one pipeline into the collector or LGTM. Add Serilog only if a specific sink or enricher is needed. Accept that the EF Core, gRPC client, and Redis instrumentation packages are still prerelease, or rely on Npgsql tracing in place of the EF Core package.

## 13. Redis client and server licence

| Item | Current version | Licence | Release date | Source | |
|---|---|---|---|---|---|
| `StackExchange.Redis` | 3.4.35; 4.0.165-alpha. GitHub now resolves the repo as `seredis/StackExchange.Redis` | MIT | 2026-11-12 | [N] ; [GH] | V |
| `Microsoft.Extensions.Caching.StackExchangeRedis` | 10.0.15 / 11.0.0 | MIT | 2026-11-10 | [N] | V |
| `Microsoft.Extensions.Caching.Hybrid` | 11.0.1 | MIT | 2026-11-21 | [N] | V |
| Redis server | 8.8.4; Redis 8 and later are RSALv2 / SSPLv1 / AGPLv3; 7.2 and earlier are BSD-3-Clause | see left | 2026-11-12 | [GH] `redis/redis` LICENSE.txt ; [DH] | V |
| Valkey server | 9.2.0 | BSD-3-Clause | 2026-11-19 | [GH] `valkey-io/valkey` ; [DH] | V |
| `Aspire.Hosting.Valkey` | 17.0.0 | MIT | 2026-11-18 | [N] | V |
| `Valkey.Glide` (alternative client) | 1.2.0 | Apache-2.0 | 2026-11-18 | [N] | V |

Recommendation: run Valkey 9.x as the server and keep `StackExchange.Redis` 3.4.35 as the client, since Valkey speaks the same protocol (U for full command parity on 9.x). This satisfies the HARD RULE without changing application code. Check which engine and version the managed provider offers before relying on newer commands.

## Unresolved questions

1. Does the HARD RULE cover infrastructure and tooling, or only libraries linked into the product? Grafana, Loki, Tempo, and k6 are AGPL-3.0, and RabbitMQ server is MPL-2.0. If the rule is literal, the chosen observability stack and broker do not comply.
2. Is OpenAPI 3.2 specifically required? It is available only on .NET 11, which is not installed and has thinner library support today.
3. Which MCP clients must connect? That decides whether a hand-written DCR endpoint is enough or CIMD is needed, since OpenIddict supports neither.
4. Does `Aspire.Hosting.Testing` 17.0 still expose the generated `Projects.*` type for a path-based `Microsoft.NET.Sdk` AppHost? The docs sample uses it, but it was not confirmed for the new model.
5. `Aspire.Npgsql.EntityFrameworkCore.PostgreSQL` has no stable 17.0.0. Either use 13.6.5, use the preview, or register the `DbContext` manually with `Aspire.Npgsql` 17.0.0; compatibility of 13.6.5 with the 17.0 hosting packages was not tested.
6. Which PostgreSQL major does the managed provider offer? `uuidv7()` needs 18 or later, and pgvector availability varies by provider.
7. `Pgvector.EntityFrameworkCore` 0.3.0 predates EF Core 10 and 11; it declares Npgsql EF 9.0.1 or later, but behaviour on 10.0.4 was not tested.
8. No firm end-of-maintenance date for MassTransit 8.x was found; relevant only if the hand-written route is rejected.
9. The Aspire CLI is not installed. Installing it runs a remote script, so it needs the user's approval as a setup step.
