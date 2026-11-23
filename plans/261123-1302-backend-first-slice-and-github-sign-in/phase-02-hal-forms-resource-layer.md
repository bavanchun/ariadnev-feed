---
phase: 2
title: "Phase 2: Generalise the HAL-FORMS resource layer"
status: complete
priority: P1
effort: 1d
dependencies: []
group: A
repo: backend
branch: feature/hal-forms-resource-layer
pr_title: "refactor(api): generalise the HAL-FORMS resource layer"
---

# Phase 2: Generalise the HAL-FORMS resource layer

## Overview

The Stage 0 layer serves exactly one resource: `Resource` is bound to `RootLinks`, and content negotiation lives inside `RootEndpoint`. Phase 8 needs typed resources, collections with `_embedded`, cursor pagination and ETags. This phase builds those reusable pieces in `Api/Hypermedia`, moves the root endpoint onto them, and keeps the public behaviour of `GET /v1` unchanged.

## Context

- Read: `AGENTS.md`, `.policy/core.md`, workspace `docs/rules/api-contract.md` (API-01 to API-09), ADR 0010.
- Current code: `src/AriadnevFeed.Api/Hypermedia/{Link,Resource,ResourceConverter,RootEndpoint,RootLinks,Template,TemplateProperty}.cs`, `src/AriadnevFeed.Api/Program.cs` (OpenAPI schema transformer for `Link`), `tests/AriadnevFeed.Api.ContractTests/OpenApiContractTests.cs`.
- The OpenAPI document is generated at build into `src/AriadnevFeed.Api/obj/openapi/v1.json` and must equal `api/openapi/v1.json` (API-08).

## Skills

`ak-cook`, `ak-worktree`, `ak-docs-seeker` (ASP.NET Core 10 OpenAPI schema generation for generic and polymorphic types), `ak-test`, `ak-code-review`.

## Requirements

1. **Typed resources.** A resource is a record with its state properties plus `_links` (a typed links record with a required `self`), optional `_embedded` (typed record) and optional `_templates` (`IReadOnlyDictionary<string, Template>`). Provide an abstract base or interface `IHalResource` exposing links, embedded and templates so one converter handles every resource. Each concrete resource gets its own OpenAPI component schema with a stable name. The root keeps its C# type `Resource` and therefore its component name `Resource` in this phase: a component is renamed through `OpenApiOptions.CreateSchemaReferenceId`, which lives in `Program.cs`, and phase 3 owns that file in this group. Phase 8 owns `Program.cs` later and renames the root to `RootResource` when it adds `FeedItem`, `FeedItemCollection`, `FeedSource` and `CurrentUser`.
2. **Representation rule.** `application/prs.hal-forms+json` includes `_templates`; `application/hal+json` omits them (behaviour of the existing `ResourceConverter`). Both are declared on every HAL operation. `Link` keeps `href` required and its optional `templated`, `title`, `type`.
3. **Negotiation.** Extract `HalNegotiation` from `RootEndpoint`: parse `Accept` (400 Problem on malformed header), choose by quality, prefer HAL-FORMS on ties, 406 Problem when neither type is acceptable, set `Vary: Accept`. Reuse it from every HAL endpoint.
4. **Results.** `HalResults.Ok(context, resource, cachePolicy)` serialises once with the chosen options, sets `Content-Type`, and for cacheable resources computes a strong `ETag` from the SHA-256 of the serialised bytes (base64url, quoted), honours `If-None-Match` (including `*` and lists) with `304` and no body, and sets `Cache-Control` from the policy (`Public(maxAge)` or `PrivateNoStore`). Weak comparison is used for `If-None-Match` as RFC 9110 requires.
5. **Cursor codec.** `CursorCodec` encodes a keyset position (a version byte, a `DateTimeOffset` in UTC ticks, a `Guid`) to base64url and decodes it, rejecting wrong length, unknown version or invalid values. Callers turn a decode failure into a 400 Problem with title `Invalid cursor`. The cursor is opaque but not secret; no signing is needed because a tampered cursor only moves the reader's own position.
6. **Problem Details.** Keep `AddProblemDetails`; add a helper that returns `application/problem+json` with `type` `about:blank`, `title`, `status`, `detail` for 400, 404 and 406 so endpoints stay uniform (API-04).
7. **Root endpoint.** `GET /v1` uses the new pieces. Its body stays `{"_links":{"self":{"href":"/v1"}}}`. No new links in this phase (phase 8 adds them).
8. **OpenAPI.** Do not edit `Program.cs` (phase 3 owns it in this group). Keep the existing `Link` schema transformer working with the new types. Express optionality with attributes on the records so the generator marks `_embedded` and `_templates` optional and `_links.self` required. Phase 8 moves the inline transformer into a shared helper when it adds new resources.

## Files owned

- Modify or create under `src/AriadnevFeed.Api/Hypermedia/`: `Link.cs`, `Template.cs`, `TemplateProperty.cs`, `ResourceConverter.cs` (generalised), `RootEndpoint.cs`, `RootLinks.cs`, `Resource.cs`, new `IHalResource.cs`, `HalNegotiation.cs`, `HalResults.cs`, `CachePolicy.cs`, `CursorCodec.cs`, `Problems.cs`. Keep the C# root type named `Resource` in `Resource.cs` (so no `RootResource.cs` in this phase), because `Program.cs` declares `.Produces<Resource>`; phase 8 renames the type and the component when it owns `Program.cs`.
- Not owned: `src/AriadnevFeed.Api/Program.cs` (phase 3 in this group, then phases 6 and 8).
- `api/openapi/v1.json` (regenerated by build).
- `tests/AriadnevFeed.Api.ContractTests/**`; new `tests/AriadnevFeed.Api.IntegrationTests/HypermediaTests.cs`.

Not owned: health mapping in `Program.cs` (phase 3).

## Implementation steps

1. Worktree and branch `feature/hal-forms-resource-layer` from backend `develop`.
2. Confirm with `ak-docs-seeker` how `Microsoft.AspNetCore.OpenApi` 10.0.15 names schemas for records and how to set a schema name (`CreateSchemaReferenceId`), and how it handles `JsonPropertyName("_links")`.
3. Write the tests below first.
4. Build the pieces in the order: negotiation, results with ETag, converter, resources, cursor codec, problems, OpenAPI helper; then switch the root endpoint.
5. Build to regenerate the contract; inspect the diff of `api/openapi/v1.json`. Expected: no change, or only additions that the new attributes cause (for example a `required` list). A renamed or removed component or property is a defect in this phase.
6. Run `oasdiff breaking` against `develop`'s contract; fix any reported error rather than accepting it.
7. Validation, `ak-code-review`, hand over.

## Tests

| Project | Test |
|---|---|
| `Api.ContractTests` | Generated contract equals committed; `GET /v1` declares both HAL media types; root schema requires `_links.self`; `oasdiff breaking` from the seed and from the previous committed contract report no error |
| `Api.IntegrationTests` (`WebApplicationFactory<ApiHost>`, the existing `PlatformContainers` fixture) | `Accept: application/hal+json` omits `_templates`; `Accept: */*` yields HAL-FORMS; `Accept: text/html` yields 406 Problem; malformed `Accept` yields 400 Problem; `Vary: Accept` present |
| `Api.ContractTests` or a new unit test class in `Api.ContractTests` | `CursorCodec` round-trips; rejects truncated, wrong-version, non-base64url input; `HalResults` ETag is stable for equal bodies and `If-None-Match` with the same tag, a list containing it, a weak form of it, or `*` returns 304 |

There is no `Api.Tests` unit project; keep pure tests of `Api` types in `Api.ContractTests` as Stage 0 did, or ask the orchestrator before adding a project.

## Roles and hand-off

- Worker: started by the Gemini orchestrator (`agy`). Read `plan.md` sections "Execution roles" and "Coordination rules" first. Leave every change uncommitted on `feature/hal-forms-resource-layer`; never commit, push, open a PR or merge.
- Git agent (Codex): commits, opens the PR titled `refactor(api): generalise the HAL-FORMS resource layer` into `develop`, waits for CI and squash-merges.
- End with the status block (`Status`, `Summary`, `Concerns/Blockers`), the validation output, the list of changed files and the PR body draft.

## Validation

```bash
cd backend
dotnet restore AriadnevFeed.slnx --locked-mode
dotnet build AriadnevFeed.slnx --no-restore -warnaserror
dotnet format AriadnevFeed.slnx --no-restore --verify-no-changes
git diff --stat -- api/openapi/v1.json     # review the regenerated contract
git show origin/develop:api/openapi/v1.json > /tmp/base-openapi.json
oasdiff breaking /tmp/base-openapi.json api/openapi/v1.json --fail-on ERR
docker run --rm -v "$PWD:/work:ro" -w /work \
  stoplight/spectral:6.17.1@sha256:3b05e6cd9d43375c454cc0c022e91b3285851043b05c3e738342ea3f84cde76d lint api/openapi/v1.json
dotnet test --project tests/AriadnevFeed.Api.ContractTests
dotnet test --project tests/AriadnevFeed.Api.IntegrationTests
dotnet test --project tests/AriadnevFeed.ArchitectureTests
k6 run load/smoke.js    # against a local `aspire run`; root behaviour unchanged
bash .policy/check-docs-parity.sh .
```

Done (CORE-12): green locally and in CI; no docs change unless README describes the hypermedia layer (it does not today).

## Risks

| Risk | Mitigation |
|---|---|
| The refactor changes the generated contract | The root body and the component name stay as they are; fix the code until the diff is empty or additive, never accept an `oasdiff` ERR |
| Computing ETags by hashing the body costs CPU | Bodies are small (≤ 50 items); measure with the k6 smoke |
| Generic base types confuse the OpenAPI generator | Use concrete records per resource and an interface only for the converter |

## Rollback

Revert the squash commit; the contract file returns with it. No data or schema change.
