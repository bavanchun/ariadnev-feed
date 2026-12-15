# Ranking live updates over server-sent events: implementation report

## Outcome

`GET /v1/rankings/events` streams `rankings-published` notices over `text/event-stream`, and the root advertises it as `liveUpdates` (`type: text/event-stream`). Every code-level acceptance criterion in the phase file has a passing test. The full backend suite passes locally. Backend PR [#87](https://github.com/bavanchun/ariadnev-feed-backend/pull/87) is open into `develop` from `feature/ranking-live-updates` (commit `c6264ca`) and has not been merged. The release section of the phase is untouched.

## Checks

| Check | Result |
|---|---|
| `dotnet build AriadnevFeed.slnx -warnaserror` (gated) | Pass, no warnings |
| `dotnet format AriadnevFeed.slnx --verify-no-changes` (gated) | Pass |
| Domain / Application / Architecture / Api.Contract / Api.Integration / Ingestion.Integration tests (gated, sequential) | 80 / 83 / 17 / 107 / 121 / 155 pass, 0 failed. One Ingestion test is an existing skip |
| `RankingEvents` integration filter, run 4 times | 12 of 12 each time, about 21 s per run |
| `oasdiff breaking` 1.39.0, develop to branch | "No breaking changes to report" |
| Spectral 6.17.1 (the pinned CI image) | 0 errors. Its one warning concerns `/v1/me` and was already there |
| `.policy/check-docs-parity.sh` (backend) | Pass, with the `source_sha256` header updated |
| lefthook pre-commit (format, secret scan) and commit-msg | Pass |
| CI on PR #87 ([run 49541041809](https://github.com/bavanchun/ariadnev-feed-backend/actions/runs/49541041809)) | All green: policy, build, integration, contract, licences, images, deploy-scripts, required |

## SSE API choice

The framing is written by hand. I checked the .NET 10 docs on Microsoft Learn: `SseItem<T>` has only `Data`, `EventId`, `EventType` and `ReconnectionInterval`. `SseFormatter.WriteAsync`, which `TypedResults.ServerSentEvents` builds on, writes only items, so it cannot send the `: keep-alive` comment that the design and ADR 0038 require. The hand-written framing is a few lines in `RankingEventFormat`, and no package was added. The OpenAPI output comes from `.Produces<string>(200, "text/event-stream")` plus a per-endpoint `AddOpenApiOperationTransformer`. That API is documented for ASP.NET Core 10, and it adds the event format description, `Cache-Control` on 200 and `Retry-After` on 503.

## Design points worth reviewing

- **No lost or repeated notices on connect.** A stream takes its queue before it reads the 7 newest publications. Live notices are then compared with the newest publication the client already has (the database's latest at connect time). So a publication committed during the connect is neither lost nor sent twice. The watcher therefore also hands over the first publication it sees after start, and each stream drops it if it is not new.
- **Connection cap.** The cap uses an `Interlocked` counter instead of `SemaphoreSlim`. The behaviour is the same, and nothing needs to be disposed at shutdown.
- **Status codes.** A malformed `Accept` header answers 400, as `HalNegotiation` does on every other resource. 406 is kept for an `Accept` that does not allow `text/event-stream`. The 503 problem uses `type: about:blank`, because the status and `Retry-After` already tell the client what to do.
- **Build-time OpenAPI generation.** That process starts hosted services, so the watcher is skipped there through the existing `IdentityServiceExtensions.IsOpenApiDocumentGeneration()`. Without the skip, the build logged a poll failure because no database is present.
- **Test timing.** All dates in the stream tests are fixed values, never compared with the clock, so the midnight-UTC class of bug cannot occur. Intervals are shortened through `Repositories:Live:*`. The only wait is a 20 ms condition poll for a slot release, bounded at 15 s.

## Deviations from the spec

1. **Options class.** `RepositoriesOptions.cs` is unchanged. The `Live` section is a separate `RepositoryLiveOptions` class bound from `Repositories:Live`, with its own validator. Both are new files in `Infrastructure/Repositories`, registered by a new `AddRepositoriesLiveOptions` in `RepositoriesServices.cs`. The reason: the API host does not bind `RepositoriesOptions`, and that class's validator enforces GitHub and archive settings that belong to the Ingestion host only. The configuration keys are the ones the spec names.
2. **Location of the format unit tests.** They are in `tests/AriadnevFeed.Api.ContractTests/RankingEventFormatTests.cs`, not `Application.Tests`. `RankingEventFormat` lives in the API project as the spec says, and `Application.Tests` does not reference the API. `CursorCodecTests` and `RepositoryMappingTests` already sit in the contract project on the same grounds.
3. **Extra files.** These were not named in the "Files" section: `RankingPublicationRow.cs` (the query result), `RepositoryLiveOptions.cs`, `RepositoryLiveOptionsValidator.cs`, and edits to `IRepositoryReader.cs`, `RepositoriesServices.cs`, `HalResultsTests.cs`, `README.md` and `docs/vi/_root/README.md`. The event type is `RankingPublicationRow`; no separate `RankingPublished` type was needed.
4. **The watcher's publication query.** It reads `LIMIT 1` through the same `GetLatestPublications` query that connecting clients use with `LIMIT 7`. If two publications land within one poll, only the newer one is announced live. Replay on reconnect still returns both.

## Open questions

- The backend `AGENTS.md` lists the API's registrations by name and now omits `AddRankingEvents` / `MapRankingEventEndpoints`, as it already omits the ranking and repository endpoints from the previous change. That file was outside my scope; consider updating it in the docs pass.
- The workspace documentation for this change is still to be done, as the phase's "Docs impact" section describes: the `overview.md` SSE path and the four `live.*` metrics in `observability.md`, in English and Vietnamese.
- Whether the stream passes through Cloudflare unbuffered is still unverified. That is the post-deploy `curl -N` check in the release section.
