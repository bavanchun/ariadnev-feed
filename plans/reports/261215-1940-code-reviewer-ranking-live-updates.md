# Code review: backend PR #87, ranking events over server-sent events

Branch `feature/ranking-live-updates` (commit `c6264ca`) into `develop`. Read-only review; no build or test was rerun (CI is green).

## Outcome

**Do not merge yet.** One critical defect blocks the merge. Each open stream keeps a PostgreSQL connection checked out for its whole 15-minute life, and the production database allows 50 connections. One high-severity correctness gap should also be fixed before merge: a client that never received an event misses a publication that lands while it reconnects. Everything else is medium or low. The five deliberate deviations are all sound.

## Scope

- Files: 23 changed, about 1,450 lines added. The core is `src/AriadnevFeed.Api/Repositories/Live/*` (4 files), the `GetLatestPublications` query and reader, the options and validator, telemetry, the root link, OpenAPI, the README (EN and VI) and three test files.
- Context read: `ModuleConnection.cs`, `PlatformServices.cs`, `Dispatcher.cs`, `RepositoryReader.CreateAsync`, `HalNegotiation.cs`, `RateLimitSetup.cs`, `ChallengeCacheHeaders.cs`, `ServiceDefaultsExtensions.cs`, `RankingStore.AddPublicationAsync`, `deploy/host/compose.yaml`.

## Critical (blocks merge)

### C1. Every open stream holds a database connection for up to 15 minutes

- Location: `RankingEventEndpoints.cs:81` (`Dispatcher dispatcher` injected from the request scope) and `:113-117` (the initial query). Supporting code: `Infrastructure/Persistence/ModuleConnection.cs:20-34` opens the connection and releases it only in `Dispose`, `PlatformServices.cs:27` registers `ModuleConnection` as scoped, `RepositoryReader.cs:433-437` reads through it, and `deploy/host/compose.yaml:35` sets `max_connections=50`.
- Cause: `Dispatcher`, `RepositoryReader` and `ModuleConnection` are all scoped. The handler resolves them from `HttpContext.RequestServices`, so the opened `NpgsqlConnection` returns to the pool only when the request scope is disposed, which is when the stream ends (after up to `MaxLifetime`, 15 minutes).
- Failure scenario: about 40 to 45 visitors keep a rankings page open. Each stream holds one physical PostgreSQL connection. The server's 50 slots (minus superuser-reserved slots and Ingestion's own connections) run out. From then on, every new connection fails with `53300 too_many_connections`, and the failure reaches:
  - every other API endpoint (rankings, feed, repositories, `/v1/me`), which return 500;
  - the `postgres` readiness check, which marks the API unready, so a restart drops every stream and triggers a reconnect herd;
  - the Ingestion host, which then cannot write the next ranking publication.

  The Npgsql pool default of 100 is never reached; PostgreSQL refuses first. The 1,000-stream cap offers no protection.
- Why CI is green: the cap test uses `MaxConnections=2`, and no test opens more streams than the pool or server allows while it calls another endpoint.
- Fix (either one):
  1. Run the initial read in its own short scope (inject `IServiceScopeFactory`, then `await using var scope = scopes.CreateAsyncScope();` and resolve `Dispatcher` from it), and dispose that scope before `WriteStreamAsync`. The watcher already does this (`RankingPublicationWatcher.cs:43-59`).
  2. The stronger fix: let the hub keep the last 7 publications that the watcher reads. `TryOpen` then returns that snapshot and the queue atomically, under the same lock as `Publish`. That removes the per-connection query and the 500 path, avoids a database burst on reconnect herds, and keeps the subscribe/read ordering exact.
- Regression test: set `Maximum Pool Size=2` in the test connection string, open 3 or more streams, then assert that `GET /v1/rankings/day` and a fourth stream still succeed.

## High (should block merge)

### H1. A client that never received an event reconnects without `Last-Event-ID` and misses a publication

- Location: `RankingEventEndpoints.cs:118-128` and `:163`. The stream never sends an `id:` unless it sends an event.
- Cause: publications arrive about once a day, but streams end every 15 minutes. Most streams therefore end without sending a single event, so the browser's `EventSource.lastEventId` stays empty and the reconnect carries no `Last-Event-ID`. The new stream sets `known` to the database's latest and replays nothing.
- Failure scenario:
  1. A tab connects at 01:59. The database's latest is Dec 14, and no event is sent.
  2. The stream reaches `MaxLifetime` at 02:14:00.
  3. Ingestion commits Dec 15 at 02:14:04.
  4. The browser waits `retry: 10000` and reconnects at 02:14:10 with no `Last-Event-ID`.
  5. The new stream reads `known = Dec 15` and sends nothing. The tab is never told about Dec 15.

  The same thing happens after any network blip or a 503/429 retry. The window is about 10 seconds per reconnect, at 96 reconnects per day per tab, so roughly 1 in 90 tabs misses each daily publication. This breaks the ADR 0038 promise ("reach a connected browser within 30 seconds") and the acceptance criterion "replays exactly the missed publications". The test `AReconnectWithLastEventIdReplaysExactlyThePublicationsMissedSince` always supplies an ID, so it cannot see the gap.
- Fix: when `known` is not null, send the current ID at open, for example as part of the first frame: `retry: 10000\nid: 2026-12-14\n\n`.
  - Under the WHATWG event-stream processing model, dispatching a frame first copies the last-event-ID buffer and only then returns early when the data is empty. An ID-only frame therefore updates `lastEventId` without firing a `message` event.
  - Do not count this frame in `live.events_sent`.
  - Update `FormatDescription`, the README route row, and the tests that expect `["retry: 10000"]`.
- Test to add: open a stream with no `Last-Event-ID` while one publication exists, close it, insert a newer publication, reconnect with the ID the first stream announced, and assert that the newer event is replayed.

## Medium (does not block merge; fix before the 0.6.0 release)

### M1. Streams expire in lockstep, and reconnect waves meet the per-IP rate limit

- Location: `RankingEventEndpoints.cs:150` (`new CancellationTokenSource(options.MaxLifetime, clock)` with no jitter), the rate limiter partitions by IP (`RateLimitSetup.cs:795-807`), and `RestPermitLimit` is 120 per 60 seconds (`appsettings.json:25`).
- Failure scenario: after a deploy or restart, every client reconnects within about 10 seconds. Every one of those streams then expires at the same moment, every 15 minutes, for as long as the tabs stay open. Through the BFF, all requests come from a few Cloudflare Worker addresses (ADR 0038 says so itself).
  - A wave of a few hundred stream opens plus normal page traffic exceeds 120 per minute on one IP.
  - The losers get 429, which `EventSource` treats as fatal: a non-200 status fails the connection with no retry. Their live updates stop silently until a reload.
  - The same applies to the 503 at the cap and to any 500 from the initial read.
- Fix:
  - Jitter the lifetime per stream, for example a uniform value in `[0.8, 1.0] × MaxLifetime`, so expiry spreads out after a herd.
  - Confirm what `RemoteIpAddress` the API sees behind the Tunnel and the Worker.
  - Make sure the BFF turns non-200 upstream answers into a retryable stream close, or retries them itself. That is frontend scope; note it for the BFF phase.

### M2. Parallel `Accept` negotiation that diverges from `HalNegotiation`

- Location: `RankingEventEndpoints.cs:241-261`, compared with `Hypermedia/HalNegotiation.cs:17-46` and `:85-190`.
- Cause: the new code reimplements negotiation with `TryParseStrictList` and a simpler ordering. It differs from the existing rules in three ways:
  - It skips `HasValidQuality`, so `text/event-stream;q=0.5;q=0.9` gets 400 from HAL routes and 200 here.
  - It does not order by parameter count.
  - It does not break ties by highest quality. With `Accept: text/event-stream;q=0, text/event-stream`, the first range wins and the client gets 406, whereas `HalNegotiation.Quality` would take q=1.
- Impact: two negotiation dialects behind one API contract. The malformed-Accept 400 and the `*/*` and `q=0` paths have no test.
- Fix: make `HalNegotiation`'s parser and quality function reusable (for example `internal static bool TryParseAcceptHeader(...)` and `Quality(...)`), and call them with the `text/event-stream` candidate. Add integration cases for a malformed header (400), `*/*` (200) and `text/event-stream;q=0, */*` (406).

## Low

- **L1. Counter overshoot can briefly refuse a stream below the cap.** `RankingEventHub.cs:37-42` increments, then decrements on rejection. At the cap, a burst of refused callers briefly pushes `_open` above `_maxConnections`. A slot freed in that moment can still be refused, which is a spurious 503. This is harmless at the scale here. A `CompareExchange` loop would make the check exact.
- **L2. The watcher broadcasts only the newest publication per poll.** `RankingPublicationWatcher.cs:54-58`: if Ingestion catches up several dates within one 15-second poll, live clients get only the newest event. Events are refetch notices and replay on reconnect covers the rest, so this is acceptable, but the class summary should say so.
- **L3. The slow-reader test only exercises the `Channel`.** `RankingEventsTests.cs:194-222` calls `hub.TryOpen` and `Publish` directly and proves that `BoundedChannelFullMode.DropOldest` works, not that a slow HTTP client stays bounded. The HTTP path is in fact bounded: Kestrel output-buffer backpressure, 14-byte heartbeats and the lifetime token. The test name overstates what it proves; it reads better as a hub unit test.
- **L4. OpenAPI does not declare the `Last-Event-ID` request header.** `RepositoriesContractTests` asserts `parameters` is absent. The description covers the header, but generated clients cannot discover it. Consider declaring it as an optional header parameter. That is additive.
- **L5. Write failures on abrupt disconnect (not verified).** `WriteStreamAsync` catches only `OperationCanceledException` when the token fired. If a transport ever throws `IOException` or `ConnectionResetException` on write after a reset, `UseExceptionHandler` would log an error for each lost client and fail to write a 500 to a started response. Kestrel normally completes writes silently after an abort, so this is only a watch item for the logs after deploy.

## Deviations the author reported

| Deviation | Verdict | Evidence |
|---|---|---|
| Hand-written framing instead of `TypedResults.ServerSentEvents` | Sound | The .NET `SseFormatter` source writes only `event`, `data` (always), `id` and `retry`. It cannot write a `:` comment, so a heartbeat would have to be a real `message` event. |
| Separate `RepositoryLiveOptions` | Sound | It keeps API-only settings out of `RepositoriesOptions`, which the Ingestion host binds and validates at start. It has its own validator, including the 100-second heartbeat bound. |
| Format tests in `Api.ContractTests` | Sound | `RankingEventFormat` lives in the Api project, and `Application.Tests` cannot reference Api without inverting the layering. |
| Atomic counter instead of `SemaphoreSlim` | Sound | The semantics match `Wait(0)`. Every exit path releases the slot exactly once: the `try`/`finally` at `RankingEventEndpoints.cs:109-138`, and `Close` is idempotent through `TryRemove`. The 503 path never takes a slot. The only cost is L1. |
| Malformed `Accept` gives 400 | Sound | It matches `HalNegotiation.cs:27-32`. The parser differs, though (M2). |

## Checked and found correct

- **Subscribe/read race:** the queue opens before the database read (`:99`, `:113`), and `ForwardAsync` drops notices with `AsOf <= known` (`:209`). A publication committed between the two steps is neither lost nor duplicated. Publications are insert-only with a unique `as_of` (`RankingStore.cs:73-89`).
- **Slot leaks:** none on client abort, exception, lifetime end, shutdown or the 406, 400 and 503 paths.
- **Unsubscribe:** `Close` completes the writer and removes the queue, and pending `WaitToReadAsync` and `WaitForNextTickAsync` tasks finish when the token fires or the timer is disposed.
- **Bounded queues:** capacity 8 with `DropOldest`, and `TryWrite` never blocks the watcher.
- **`Last-Event-ID`:** only an exact `yyyy-MM-dd` with a single header value is accepted. Replay is strictly after the date, at most 7, oldest first. The `MaxTake` guard sits in the handler.
- **Timers:** the heartbeat and lifetime timers use the injected `TimeProvider`. A heartbeat tick that lands while an event is being written is kept, not lost.
- **Buffering:** no response compression, output cache, response caching, request-timeout or HTTP logging middleware sits in the pipeline. `DisableBuffering` is called, and there is an explicit flush after the opening frames and after every write.
- **Shutdown:** `ApplicationStopping` is linked into the stream token, so streams end before Kestrel drains.
- **Watcher:** the poll uses its own short scope. Database failures are logged and counted, cancellation on shutdown is not counted, and `PeriodicTimer` never overlaps polls.
- **Telemetry:** the four metric names match the spec exactly (`ariadnevfeed.repositories.live.connections`, `.connections_rejected`, `.events_sent`, `.watch_failures`). There is no custom span.
- **OpenAPI:** the diff is additive (a new path, and a new required property on a response schema). The contract test pins `text/event-stream` to this single operation.
- **CORE-08:** no plan, phase or rule codes appear in code, tests or comments. The README is updated in English and Vietnamese.
- **Test timing:** the replay and heartbeat tests are deterministic, because the replay is written before `ForwardAsync` can consume a tick. The only wall-clock assertion is the poll-plus-2-seconds acceptance check, which carries a small flake risk on a saturated host.

## Recommended actions

1. Fix C1, preferably by letting the hub serve a snapshot of the last 7 publications, and add the pool-exhaustion regression test.
2. Fix H1 by sending `id: <known>` at open, with a reconnect-without-ID test.
3. Fix M1 by jittering `MaxLifetime`, and note the fatal non-200 behaviour of `EventSource` for the BFF phase.
4. Fix M2 by reusing the `HalNegotiation` parser, and add the 400, `*/*` and `q=0` cases.
5. Low items are optional.

## Unresolved questions

- What client IP does the API see for BFF requests behind the Cloudflare Tunnel? This decides how severe M1 is.
- Will the BFF route (`/api/live/rankings`) pass an ID-only frame through unchanged? It should, if it streams bytes through as ADR 0038 says.

Status: DONE_WITH_CONCERNS
Summary: PR #87 is well structured and handles cap release, shutdown, framing and replay bounds correctly, but each open stream holds a PostgreSQL connection for its whole lifetime, which exhausts `max_connections=50` and takes the API and Ingestion down at about 40 viewers (blocks merge). Clients that reconnect without a `Last-Event-ID` can miss a publication.
Concerns/Blockers: C1 blocks the merge into develop. H1 should be fixed in the same PR.

---

## Re-review of commit 8e5549f

I reviewed only the delta `c6264ca..8e5549f`: 12 files, +521/−158. I reran nothing; the PR checks on head `8e5549f` are all green (build, contract, integration, images, licences, policy, required).

### Outcome

**Nothing blocks the merge into develop.** C1 and H1 are fixed and covered by tests that would have failed on `c6264ca`. M1, M2, L2, L4 and L5 are addressed. One new medium issue remains: the startup-wait 503 is not answered promptly, contrary to the README. It should be fixed before the 0.6.0 release but does not block develop.

### Findings checked

**Thread safety and ordering of the in-memory snapshot (`RankingEventHub.cs`): correct.** `TryOpen`, `Close`, `ReadRecentAsync` and `Update` all use one `Lock`, so subscribing, reading the snapshot and fanning out are serialised. For any publication P, relative to stream S:

| When the poll that sees P runs | What S gets | Result |
|---|---|---|
| Before S's `TryOpen` | P is in S's snapshot; nothing is queued | Correct |
| Between `TryOpen` and the snapshot read | P is queued and in the snapshot; `known = P`, so `ForwardAsync` drops the queued copy | No duplicate |
| After the snapshot read | P is queued; `known` is older | Sent once |

The remaining cases are also safe:

- **Startup wait.** The first `Update` only sets `_recent` and completes `_loaded`, without queueing. Waiting streams read the snapshot after the wait, so nothing is lost or doubled. `RunContinuationsAsynchronously` keeps the continuations out of the lock.
- **Failed poll.** `_recent` and `_loaded` stay untouched. The next success queues every publication newer than the previous newest, oldest first, so a catch-up after an outage delivers all of them. This also fixes L2.
- `_recent` is replaced by a fresh array copy and never mutated, so returning the reference is safe.
- The cap is now exact, because the count is checked under the lock (fixes L1). `Close` removes the stream once under the lock.

**Scoped database services on the stream path: none left.** `StreamAsync` no longer takes `Dispatcher` (`RankingEventEndpoints.cs:80-85`), and only the watcher's short scope queries the database (`RankingPublicationWatcher.cs:48-57`). Anonymous requests do not touch the database in authentication. OpenIddict's EF context gets `ModuleConnection.Connection` in a closed state, and EF opens and closes a closed external connection per operation, so it does not hold the connection the way `RepositoryReader.GetOpenConnectionAsync` did.

**Cap-slot release on the startup-wait 503 path: correct.** The wait sits inside the `try` whose `finally` calls `hub.Close(queue)` (`RankingEventEndpoints.cs:105-138`). It covers the 503, a client abort (`Results.Empty`), host stopping, and any exception.

**H1 replay and ID ordering: correct.**
- `Opening(replay.Count == 0 ? known : null)` (`:180`) sends the ID only when nothing is replayed.
- When something is replayed, the last replayed event is always `recent[0]`, which equals `known`. The replay is oldest first and includes the newest whenever `lastSeen < known`. The ID therefore ends at the newest publication.
- A client that drops mid-replay keeps the last ID it received and gets the rest on reconnect.
- A `Last-Event-ID` set in the future gets `id: known` back, which is harmless.

**Pool regression test: it exercises the limit.** `OpenStreamsHoldNoDatabaseConnection` sets `Maximum Pool Size=2` and opens 5 streams, each of which must deliver its opening frame. It then calls `/v1/rankings/day`, which reads the database, under a 5-second deadline. On `c6264ca`:
- The third stream's handler would block on the pool, because headers were sent only after the read, for Npgsql's 15-second pool wait. It would then fail with 500, so `EventStream.OpenAsync` would fail its 200 assertion.
- With only two streams, the ranking read would still miss its 5-second deadline.

It is a genuine regression test. `AClientThatNeverReceivedAnEventStillGetsAPublicationCommittedWhileItReconnects` likewise fails on the old code, because there is no `id:` line.

**M1, M2 and lows:**
- Lifetime jitter is in `[0.9, 1.0) × MaxLifetime`, sampled per stream.
- Negotiation now uses `HalNegotiation.TryParseAcceptHeader` and `Quality`, made `internal`, with a 7-case integration theory.
- `IOException` on disconnect completes quietly, and a log-sink test proves no error is logged.
- `Last-Event-ID` is declared as an optional header parameter, an additive OpenAPI change.
- The hub tests are now unit tests in `Api.ContractTests`, and the slow-reader test is honestly a hub test (fixes L3).
- CORE-08 is clean, and the README is updated in English and Vietnamese with a refreshed `source_sha256`.

### New medium issue (does not block develop; fix before the 0.6.0 release)

**R1. The startup-wait 503 arrives only after the stream's whole lifetime, not promptly.**

- Location: `RankingEventEndpoints.cs:108-129`. `ReadRecentAsync(stream.Token)` waits on the linked token, whose only time bound is the jittered lifetime of 13.5 to 15 minutes.
- When it triggers: the watcher's first poll, run in `StartAsync`, fails. For example, PostgreSQL is unreachable or restarting when the API boots, or it stays down afterwards. `_loaded` then stays incomplete until a later poll succeeds.
- Failure scenario:
  1. The database is down at boot and stays down for several minutes.
  2. Every stream request parks without sending a byte, while holding a cap slot.
  3. Cloudflare answers 524 after its 125-second proxy read timeout. Through the BFF, `EventSource` treats that non-200 answer as fatal, so the tab stops trying.
  4. If the database stays down for the full lifetime, the API finally sends the 503 with `Retry-After` 13.5 to 15 minutes later, to a client that has long gone.
  5. Meanwhile parked requests can fill the 1,000 slots.
- Doc mismatch: the README now says the API "answers `503` with `Retry-After: 30` ... before it has first read the publications", which the code does not do promptly.
- Test gap: no test covers this path.
- Fix: bound the wait with its own short timeout, for example `CancelAfter(min(PollInterval, 10 s))` linked with the request token. On that timeout, answer `Unavailable(...)` (`Retry-After: 30`). Add an integration test that starts the factory with an unreachable `ConnectionStrings:platform` and asserts a prompt 503 with `Retry-After`.

### Low notes

- **R2. A failed first read delays startup.** `RankingPublicationWatcher.StartAsync` runs the first poll inline. App hosted services start before the web server, so an unreachable database delays startup by up to Npgsql's connect timeout (15 seconds by default) before Kestrel listens. Startup continues afterwards because the exception is caught. This is acceptable; it is noted only for anyone reading startup timing.
- **R3. Very small lifetimes can fall below the heartbeat.** With jitter, a configured `MaxLifetime` only slightly above `HeartbeatInterval` can produce a lifetime below one heartbeat. The validator checks the unjittered value. This only matters in tests with tiny intervals.

### Re-review status

Status: DONE_WITH_CONCERNS
Summary: Commit 8e5549f fixes the connection hold and the reconnect gap. The snapshot's ordering against subscribe holds in every interleaving, no stream path resolves a scoped database service, slots are released on every path, and the new pool test would have failed on the old code. Nothing blocks the merge into develop.
Concerns/Blockers: R1 is the only concern. The "not loaded yet" 503 comes only after the full 13.5 to 15 minute lifetime instead of promptly, unlike the README, and has no test. Fix it before the 0.6.0 release.
