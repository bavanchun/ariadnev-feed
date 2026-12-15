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

## Review fixes

These fixes answer the review in [261215-1940-code-reviewer-ranking-live-updates.md](261215-1940-code-reviewer-ranking-live-updates.md). They are commit `8e5549f` on `feature/ranking-live-updates`, and the PR body has a "Review fixes" section.

### Outcome

The merge blocker is fixed and proven by a regression test: open streams no longer hold database connections. On the previous code that test fails with an Npgsql pool timeout; I ran it against the old stream code with the new test file to check. The high, medium and low findings are all addressed. Every check passes locally; CI on `8e5549f` is green on every job (policy, build, integration, contract, licences, images, deploy-scripts, required).

### What changed

- **C1, database connections.** `RankingEventHub` keeps the 7 newest publications, and a stream reads them from memory.
  - `RankingPublicationWatcher` reads them once in `StartAsync`, before the host finishes starting, and then on every poll. A failed poll leaves the last good list in place, and the next poll replaces it.
  - A stream still opens its queue before it reads, so the no-miss and no-duplicate guarantee holds.
  - Until the first successful read, streams wait. A stream that ends while waiting (lifetime, host stop) answers 503 with `Retry-After`; a client that leaves gets nothing.
  - Test `OpenStreamsHoldNoDatabaseConnection`: with `Maximum Pool Size=2`, 5 open streams, `/v1/rankings/day` still answers within 5 s.
- **H1, reconnect gap.** `RankingEventFormat.Opening(id)` writes `retry: 10000` plus `id: <newest asOf>` when nothing is replayed. When there is a replay, the opening frame has no `id:`, and the last replayed event carries the newest ID. Announcing it first would let a client that drops mid-replay skip the rest. The ID-only frame is not counted in `live.events_sent`. Test: a publication committed between two connections reaches the second one, through replay or live.
- **M1, lifetime jitter.** `RankingEventFormat.Lifetime(max, sample)` shortens the lifetime by up to a fixed 10% (`LifetimeJitter`), using `Random.Shared` per stream. Unit tests check the bounds and refuse a sample outside [0, 1). The integration lifetime test checks the lower bound.
- **M2, negotiation.** `HalNegotiation.TryParseAcceptHeader` and `Quality` are now `internal`, and the stream uses them. The old `TryParseStrictList` code is gone. Integration cases: malformed header (400, two kinds), `q=0` (406), `q=0, */*` (406), `q=0, text/event-stream` (200), `*/*` and `text/*` (200).
- **Low findings:**
  - **L1:** the cap is checked under the hub's lock, so it is exact. A hub test runs five refusals at the cap and closes a stream twice.
  - **L2:** the watcher reads 7 publications per poll, and the hub queues every one newer than the last read, oldest first. Test: three publications inserted in one statement arrive as three events in order.
  - **L3:** the slow-reader proof moved to `tests/AriadnevFeed.Api.ContractTests/RankingEventHubTests.cs` as a hub unit test, as the review suggested. That file also tests the wait for the first read and that the first read queues nothing.
  - **L4:** OpenAPI declares an optional `Last-Event-ID` header parameter (`format: date`), and the contract test asserts it. `oasdiff` stays clean.
  - **L5:** an `IOException` or cancellation while the token or `RequestAborted` has fired ends the stream quietly. Test: three streams dropped by the client leave no log entry at error level or above.
- **Docs.** The README route row (English and Vietnamese, parity passes) describes the opening `id:`, the lifetime jitter, the memory-only read and the 503 before the first read.

### Checks

| Check | Result |
|---|---|
| `dotnet build AriadnevFeed.slnx -warnaserror` (gated) | Pass |
| `dotnet format --verify-no-changes` (gated) | Pass |
| Tests (gated, sequential) | Domain 80, Application 83, Architecture 17, Api.Contract 117, Api.Integration 131, Ingestion.Integration 155 + 1 existing skip; 0 failed |
| `oasdiff breaking` 1.39.0 against develop | No breaking changes |
| Docs parity, lefthook pre-commit and pre-push | Pass |

### Deviations and notes

- The spec's watcher query was `LIMIT 1`. It now reads `LIMIT 7`: still one small indexed query per instance per poll, and it serves both the snapshot and the "broadcast every newer publication" fix.
- `HalNegotiation.cs` was changed minimally: two `private` methods became `internal`, with doc comments, as the coordinator allowed.
- The lifetime jitter is fixed at 10%, not configurable.

### Open questions

- `EventSource` treats a non-200 answer as fatal, so a 429 or 503 stops live updates in that tab until a reload. The BFF route (frontend phase) should turn such answers into a retryable stream close. The client address the API sees behind the Tunnel and the Worker, which decides how often the per-IP rate limit is hit, is still unverified.

### Re-review fix (commit `58bc72b`)

R1 from the re-review is fixed. When the first read of the publications has failed, a new stream now answers promptly instead of staying silent until its lifetime ends.

- **Bounded wait:** the wait is bounded by the poll interval, never more than 10 seconds. That is a fixed constant in `RankingEventEndpoints`; I added no new option, because the existing options already set the poll interval. When the wait expires, the stream answers 503 Problem Details with `Retry-After: 30`, and the existing `finally` gives its slot back. A client that leaves while waiting gets nothing.
- **Lifetime floor:** `RankingEventFormat.Lifetime(max, sample, minimum)` never returns less than one heartbeat interval. When the heartbeat is longer than the lifetime, it returns the lifetime unjittered. This covers R3.
- **Integration test:** `WhileThePublicationsCannotBeReadAStreamAnswersServiceUnavailableWithinOnePoll`.
  - It renames the publications table before the host starts, so every read fails, including the one during start-up. The rest of the API starts normally. A fully unreachable database would also stop the identity start-up services, so it cannot be used here.
  - It checks for a 503 with `Retry-After: 30` within one poll (1 s) plus a 5 s margin, and that no slot is held afterwards.
  - It then restores the table and shows that the next stream opens with `id:` set to the newest publication.
  - A `finally` restores the table if the test fails.
- **Unit tests:** two new cases for the lifetime floor.
- **README:** the English and Vietnamese route rows now state the bounded wait and the heartbeat floor. The parity check passes.
- **Checks:**
  - Build with `-warnaserror` and `dotnet format` are clean, and `oasdiff` reports no breaking changes.
  - Tests: Domain 80, Application 83, Architecture 17, Api.Contract 120, Api.Integration 132, Ingestion.Integration 155 plus 1 existing skip, 0 failed.
  - Lefthook pre-commit passes.
  - CI on `58bc72b` is green on every job.
- **R2:** a failed first read delays host start by up to the connect timeout. I left this as accepted in the re-review.
