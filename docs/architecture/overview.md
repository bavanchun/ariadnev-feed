# Architecture overview

This is the agreed architecture for the foundation and the stages that build on it. The [roadmap](../roadmap/roadmap.md) identifies when each product surface enters scope.

## System context

The browser receives server-rendered pages from Cloudflare Workers. The web app's calls to the API go through the BFF on Workers ([Web application and BFF](#web-application-and-bff)). The two .NET hosts share PostgreSQL and use gRPC for direct calls and RabbitMQ for events. Aspire starts the local services, including the Grafana stack (local, or internal on the production host) that receives telemetry. See [ADR 0006](../adr/0006-share-clean-architecture-layers.md), [ADR 0013](../adr/0013-use-aspire-for-local-development.md), [ADR 0014](../adr/0014-use-tanstack-start-workers-bff.md) and [ADR 0034](../adr/0034-host-ariadnevfeed-on-asus.md).

```mermaid
flowchart TD
    accTitle: AriadnevFeed system context
    accDescr: The browser uses Cloudflare Workers. The API and Ingestion use shared services and send telemetry to the Grafana stack (local, or internal on the production host).
    Browser["Browser"] -->|"HTTPS"| Workers["Cloudflare Workers · SSR / BFF"]
    Workers -->|"HTTPS · HAL-FORMS"| Api[".NET API"]
    Api -->|"gRPC"| Ingestion[".NET Ingestion"]
    Api -->|"Publish"| Broker["RabbitMQ"]
    Broker -->|"Deliver"| Ingestion
    Api --> Pg["PostgreSQL"]
    Ingestion --> Pg
    Api --> Cache["Valkey"]
    Ingestion --> Cache
    Api -->|"OTLP"| Grafana["Grafana stack (local, or internal on the production host)"]
    Ingestion -->|"OTLP"| Grafana
```

## Production runtime

In the planned production deployment on the owner's ASUS workstation ([ADR 0034](../adr/0034-host-ariadnevfeed-on-asus.md)), all inbound public API traffic (`feed-api.ariadnev.com`) arrives through a Cloudflare Tunnel terminating on `cloudflared` (`10.130.250.10`), which forwards to `api:8080` (`10.130.250.20`). Fixed stack subnets sit inside `10.130.224.0/19` ([ADR 0036](../adr/0036-move-the-feed-subnets-out-of-the-docker-address-pool.md)). A dedicated nftables table (`inet ariadnev_feed`, loaded by `ariadnev-feed-firewall.service`) filters traffic from the feed bridges: the host accepts only UDP DNS on `172.17.0.1:53` and replies to the loopback Grafana connection, and forwarding to private, LAN, Tailscale (`100.64.0.0/10`) and link-local (`169.254.0.0/16`) addresses is dropped. Outbound public traffic is limited to TCP 443, plus TCP and UDP 7844 for the tunnel connector. Named volumes store PostgreSQL, RabbitMQ, and telemetry data; systemd user timers run nightly backups, weekly restore verification, and host security audits.

```mermaid
flowchart TD
    accTitle: Production runtime on ASUS behind Cloudflare Tunnel
    accDescr: Public HTTPS traffic crosses Cloudflare edge through cloudflared inside the edge subnet to the .NET API, connecting across isolated internal data and egress subnets under host egress firewall rules alongside persistent volumes and systemd backup timers.
    Internet["Internet / Workers BFF"] -->|"HTTPS (feed-api.ariadnev.com)"| CfEdge["Cloudflare edge (cache bypass + HTTPS redirect)"]
    subgraph Edge["Network: edge (10.130.250.0/24)"]
        Cf["cloudflared (10.130.250.10)"] -->|"HTTP api:8080"| ProdApi["AriadnevFeed.Api (10.130.250.20)"]
    end
    CfEdge <-->|"Outbound Cloudflare Tunnel"| Cf
    subgraph Data["Network: data (10.130.251.0/24, internal, no egress)"]
        ProdApi -->|"gRPC"| ProdIng["AriadnevFeed.Ingestion"]
        ProdApi --> ProdPg["PostgreSQL 18 (pgvector)"]
        ProdIng --> ProdPg
        ProdApi <--> ProdRmq["RabbitMQ 4.3.7"]
        ProdIng <--> ProdRmq
        ProdApi --> ProdVal["Valkey 9.2.0"]
        ProdIng --> ProdVal
        ProdApi -->|"OTLP"| ProdOtel["otel-lgtm 0.41.1"]
        ProdIng -->|"OTLP"| ProdOtel
    end
    subgraph Egress["Network: egress (10.130.252.0/24)"]
        ProdIng --> EgressGw["Egress via AddressGuard"]
    end
    PublicWeb["Public Internet"]
    EgressGw -->|"Approved RSS feeds"| PublicWeb
    subgraph Ops["Network: ops (10.130.253.0/24)"]
        ProdOtel --> OpsLoop["Grafana loopback endpoint"]
    end
    GrafanaOp["Local operator Grafana"]
    OpsLoop -->|"Loopback 127.0.0.1:13000 only"| GrafanaOp
    subgraph Volumes["Named volumes and systemd user timers"]
        ProdPg --- VolPg[("pg-data")]
        ProdRmq --- VolRmq[("rabbitmq-data")]
        ProdOtel --- VolOtel[("lgtm-data")]
        Timers["systemd user timers: nightly backup, weekly restore-check, weekly host-audit"] --> VolPg
    end
    Blocked["LAN / Tailnet / Link-local"]
    Edge -->|"Firewall boundary (10.130.224.0/19 DENY LAN/tailnet/link-local)"| Blocked
    Egress -->|"Firewall boundary (10.130.224.0/19 DENY LAN/tailnet/link-local)"| Blocked
```

## Web application and BFF

The frontend is a TanStack Start app rendered on the server for Cloudflare Workers. Screens call server functions, and only the server calls the backend, through the client generated from the committed OpenAPI contract. Server functions return view models, never an access, refresh or ID token. The browser visits the API origin itself only as top-level navigations during sign-in and sign-out. See [ADR 0014](../adr/0014-use-tanstack-start-workers-bff.md) and [ADR 0023](../adr/0023-store-bff-sessions-in-durable-objects.md).

**Session store.** Each session ID has its own SQLite-backed Durable Object holding the tokens, a user summary and a CSRF token. The browser holds only the session ID, in the `__Host-av-session` cookie (`HttpOnly`, `Secure`, `SameSite=Lax`, `Path=/`). A session ends after 14 idle days or 30 days in all. The same store keeps each pending sign-in (state, nonce, PKCE verifier and return path), which is read once and expires after 10 minutes. The object serialises token refresh, so concurrent requests redeem a refresh token once; only `invalid_grant` ends the session. A state-changing request must pass an origin check and carry the session's CSRF token; the sign-in start (`POST /auth/github`) needs the origin check only. Sign-out tries to revoke the refresh token, then destroys the session and clears the cookie even if revocation fails.

**Feature availability.** A feature that depends on the API is on when the root resource (`GET /v1`) carries its link relation. Some relation names are still only expected, because the backend has not published them; `src/lib/api/features.ts` in the frontend marks them. Sign-in also needs `OIDC_ISSUER`, `OIDC_CLIENT_ID` and a discovery document that answers at a link on the issuer's origin. For each feature the server reports `available`, `unavailable` or `unreachable`; with no API base URL configured, every feature is `unavailable`. It keeps the anonymous root document in memory for 60 seconds, and a request that carries a token never uses that copy.

**Rankings in the web app.** The web app defines the `rankings`, `repositories` and `liveUpdates` relations in `features.ts`. The backend now publishes all three. The web app reads rankings, repository pages and compare through its BFF server functions, with the public ETag cache. A BFF route, `GET /api/live/rankings`, streams the API's `liveUpdates` relation (`/v1/rankings/events`) to the browser. The route is anonymous. It forwards only the `Last-Event-ID` header, which it takes from a `lastEventId` query value that the client sends on reconnect. It answers `404` when the API does not offer the relation, converts upstream `503` and `429` responses into a short `200` `text/event-stream` `unavailable` event, and includes a valid integer `Retry-After` value as seconds in that event. Other upstream failures return a bodyless `502`. The API closes each stream after 13.5 to 15 minutes. Cloudflare Workers allow a stream that long: a streaming HTTP response has no wall-time limit, and waiting on I/O is not CPU time. On each `rankings-published` notice, the browser refetches the rankings and repository views it shows. When the stream reopens after an error or a long-hidden tab, it revalidates those views once to recover publications missed while disconnected. Reconnects use backoff starting at 10 seconds; an `unavailable` event's retry deadline takes precedence, with jitter never below that deadline.

## Backend project dependencies

Arrows point from the dependent project to its dependency. Both hosts compose the same layers and share generated protobuf contracts at their edges. Domain has no project dependencies. The AppHost registers hosts by path with `AddDotnetProject`. Its dashed arrows show local orchestration. See [ADR 0006](../adr/0006-share-clean-architecture-layers.md) and the [backend scaffold](../../plans/261122-1512-foundation-scaffold-and-governance/phase-03-backend-scaffold.md).

```mermaid
flowchart TD
    accTitle: Backend project dependencies
    accDescr: The two hosts depend on Application, Infrastructure, Contracts and ServiceDefaults. Dependencies within the shared layers point toward Domain.
    AppHost["AppHost"] -.->|"Registers by path"| Api["Api"]
    AppHost -.->|"Registers by path"| Ingestion["Ingestion"]
    Api --> Application
    Api --> Infrastructure
    Api --> Contracts
    Api --> ServiceDefaults
    Ingestion --> Application
    Ingestion --> Infrastructure
    Ingestion --> Contracts
    Ingestion --> ServiceDefaults
    Infrastructure --> Application
    Application --> Domain
```

## Modules and schemas

Both .NET hosts share one PostgreSQL database partitioned into five module-owned schemas (`platform`, `ingestion`, `feed`, `identity`, and `repositories`), each with its own `IModuleDbContext` and `<schema>.__ef_migrations` table. A scoped `ModuleConnection` and `UnitOfWork` enlist every resolved module `DbContext` into a single PostgreSQL transaction so state changes and outbox/inbox writes commit atomically. `Feed` updates its read model only from `ingestion.feed-entry-discovered.v1` events and never reads the `ingestion` schema directly. `Repositories` holds the storage for repository growth rankings (tracked repositories, name aliases, star snapshots partitioned by month, job runs, ranking runs, entries and publications), which the Ingestion host's collection jobs fill and the API host reads ([Rankings read path](#rankings-read-path)); it shares no types with the other feature modules ([ADR 0037](../adr/0037-collect-star-snapshots-and-rank-repositories.md)). See [ADR 0026](../adr/0026-ingest-feeds-through-module-schemas-and-the-outbox.md), [ADR 0027](../adr/0027-issue-tokens-to-the-bff-through-openiddict.md), and the [Stage 1A slice evidence](../roadmap/evidence/backend-first-slice-evidence.md).

```mermaid
flowchart LR
    accTitle: Backend modules, hosts and PostgreSQL schemas
    accDescr: The API host loads Platform, Feed, Identity and Repositories. The Ingestion host loads Platform with messaging, Ingestion, Feed with its inbox consumer and Repositories. Each module owns one schema in PostgreSQL.
    subgraph Hosts["Backend hosts"]
        ApiHost["AriadnevFeed.Api"]
        IngHost["AriadnevFeed.Ingestion"]
    end
    subgraph Modules["Modules"]
        PlatformMod["Platform · Outbox, Inbox, UnitOfWork"]
        IngestionMod["Ingestion · Poller, AddressGuard, Parser"]
        FeedMod["Feed · Read model, Queries, Processor"]
        IdentityMod["Identity · ASP.NET Identity, OpenIddict"]
        RepositoriesMod["Repositories · Discovery, snapshots, rankings and read queries"]
    end
    subgraph Postgres["PostgreSQL (platform database)"]
        PlatformSchema[("schema: platform")]
        IngestionSchema[("schema: ingestion")]
        FeedSchema[("schema: feed")]
        IdentitySchema[("schema: identity")]
        RepositoriesSchema[("schema: repositories")]
    end
    ApiHost --> PlatformMod
    ApiHost --> FeedMod
    ApiHost --> IdentityMod
    ApiHost --> RepositoriesMod
    IngHost --> PlatformMod
    IngHost --> IngestionMod
    IngHost --> FeedMod
    IngHost --> RepositoriesMod
    PlatformMod --> PlatformSchema
    IngestionMod --> IngestionSchema
    FeedMod --> FeedSchema
    IdentityMod --> IdentitySchema
    RepositoriesMod --> RepositoriesSchema
    PlatformMod <-->|"platform.events · retry · dead"| Broker["RabbitMQ"]
```

### RSS ingestion to HAL-FORMS API path

`SourcePollingService` claims due sources with `FOR UPDATE SKIP LOCKED`, fetches outside any transaction through `AddressGuard`, writes `ingestion.seen_entries` and `platform.outbox_messages` (with W3C `trace_parent` and `trace_state`) in one transaction, publishes with confirms to `platform.events`, and projects into `feed.items` inside the idempotent inbox transaction. Clients read the projection through `GET /v1/feed/items` and `GET /v1/feed/items/{id}` with opaque keyset cursors and strong ETags.

```mermaid
sequenceDiagram
    accTitle: RSS ingestion through outbox and RabbitMQ to HAL-FORMS API
    accDescr: Ingestion polls an approved feed outside a transaction, writes seen entries and outbox rows atomically, publishes to RabbitMQ with trace context, consumes into the feed schema, and serves items from the API.
    participant Poller as Ingestion · SourcePollingService
    participant FeedSrc as Approved RSS source
    participant Pg as PostgreSQL (ingestion · platform · feed)
    participant Pub as OutboxPublisher
    participant Broker as RabbitMQ (platform.events)
    participant Inbox as InboxConsumer · FeedEntryDiscoveredProcessor
    participant Api as API · /v1/feed/items
    Poller->>Pg: Claim due source (FOR UPDATE SKIP LOCKED)
    Poller->>FeedSrc: Conditional GET via AddressGuard (outside tx)
    FeedSrc-->>Poller: 200 RSS/Atom XML (<= 2 MiB)
    Poller->>Pg: One UnitOfWork tx: ingestion.seen_entries + platform.outbox_messages (trace_parent)
    Pub->>Pg: Claim unpublished outbox rows
    Pub->>Broker: Publish with confirms (send platform.events)
    Pub->>Pg: Mark published_at
    Broker->>Inbox: Deliver message (process platform.events)
    Inbox->>Pg: One UnitOfWork tx: platform.inbox_messages + feed.sources + feed.items
    Inbox-->>Broker: BasicAck
    Api->>Pg: Keyset query on feed.items (IX_items_listed_at_id)
    Api-->>Api: Serialize HAL-FORMS/HAL + strong ETag + Cache-Control
```

### Repository discovery and snapshots

`RepositoryCollectionService` runs in the Ingestion host, the only one with public egress. Each job claims its run for the day, so a second instance does not repeat it, and resumes from what is stored. GitHub and GH Archive are read outside any transaction through `AddressGuard` ([ADR 0037](../adr/0037-collect-star-snapshots-and-rank-repositories.md)). Days are UTC days.

```mermaid
sequenceDiagram
    accTitle: Repository discovery and daily star snapshots
    accDescr: Ingestion claims each job run, keeps partitions ahead, searches GitHub and optionally counts GH Archive watch events to find repositories, stores one star count per active repository in batches, then applies exclusions, eviction and retention.
    participant Jobs as Ingestion · RepositoryCollectionService
    participant Pg as PostgreSQL (repositories)
    participant Gh as GitHub (or local stand-in)
    participant Arc as GH Archive
    Jobs->>Pg: Claim the job run in job_runs (one owner per job and day)
    Jobs->>Pg: Create the snapshot partitions two months ahead
    Jobs->>Gh: Search recently created and established repositories
    Gh-->>Jobs: Up to 1,000 results per star range
    Jobs->>Pg: One transaction per page: admit candidates under the cap
    opt Archive switched on, from 01:00 UTC
        Jobs->>Arc: Stream the previous day's 24 hourly files and count watch events
        Jobs->>Gh: Resolve unknown names by GraphQL
        Jobs->>Pg: Admit those with enough stars
    end
    loop Active repositories without today's count, 100 at a time
        Jobs->>Gh: Read by node ID (outside tx)
        Jobs->>Pg: One transaction per batch: snapshot, fields, rename alias or gone
    end
    Jobs->>Pg: After the sweep: exclusions, eviction, retention
```

### Rankings read path

The API host serves the published rankings, one repository and its star history under `/v1`. The root resource advertises the templated `rankings` and `repositories` links. `RepositoryReader` in Infrastructure reads the `repositories` schema with parameterised Npgsql commands, and each request costs a fixed number of commands whatever the page size: four for a ranking page, four for a repository and two for a star-history page. The 90-day trends of every repository on a page come from one batched query.

| Resource | Route | Cache |
|---|---|---|
| `Ranking` | `GET /v1/rankings/{period}{?cursor,limit}`, `period` is `day`, `week` or `month` | `public, max-age=300` with a strong ETag |
| `Repository` | `GET /v1/repositories/{owner}/{name}` | `public, max-age=300` with a strong ETag |
| `StarHistory` | `GET /v1/repositories/{owner}/{name}/star-history{?cursor}` | `public, max-age=3600` with a strong ETag |

- A ranking cursor names the ranking run and the last rank read, so paging stays on one publication after a newer one arrives. At most the first 100 places are reachable. Before the first publication of a period the API answers 404 with the problem type `https://feed.ariadnev.com/problems/ranking-not-published`.
- A repository is found by its current name, then by a former name; a former name answers with the canonical `self` link. A `gone` or `excluded` repository answers 404 and is left out of ranking pages, language totals and related repositories; the ranks of the others are not renumbered.
- Days without a stored count stay null in `trend`, `weeklyRankHistory` and `dailyNetChange`; nothing is interpolated.
- Star history pages backwards through windows of at most 366 days, with a `previous` cursor that encodes the window end.

### Ranking live updates

The API host has no RabbitMQ consumer, so it learns of a new publication from PostgreSQL ([ADR 0038](../adr/0038-deliver-ranking-changes-over-server-sent-events.md)). In each API instance, `RankingPublicationWatcher` reads the 7 newest rows of `repositories.ranking_publications` once at start and then every 15 seconds: one query per instance, whatever the number of streams. `RankingEventHub` keeps that list in memory and writes a notice into every subscriber's channel for each publication newer than the last one read. A stream never touches the database, so open streams hold no PostgreSQL connection. Each channel holds 8 notices and drops the oldest, because a notice only says "reload". The root resource advertises the stream as `liveUpdates` with `type: text/event-stream`; it is the one API-02 exception.

```mermaid
sequenceDiagram
    accTitle: Ranking publication to a server-sent event
    accDescr: The Ingestion host commits a publication row; each API instance polls for it, fans a notice out to its open streams, and each stream writes a rankings-published event with the as-of date as its id.
    participant Jobs as Ingestion · ranking job
    participant Pg as PostgreSQL (repositories.ranking_publications)
    participant Watch as API · RankingPublicationWatcher
    participant Hub as API · RankingEventHub
    participant Stream as API · GET /v1/rankings/events
    participant Client as Client
    Jobs->>Pg: Commit the publication of the day
    Client->>Stream: GET with Accept text/event-stream (and Last-Event-ID after a reconnect)
    Stream->>Hub: Subscribe (refused with 503 and Retry-After 30 at the cap)
    Stream->>Hub: Read the 7 newest publications from memory
    Stream-->>Client: retry 10000 (with id of the newest when nothing is replayed), then replay after Last-Event-ID (at most 7)
    loop Every 15 seconds
        Watch->>Pg: 7 newest publications
        Watch->>Hub: Refresh the list and broadcast each newer one
    end
    Hub-->>Stream: Notice (bounded channel, drop oldest)
    Stream-->>Client: id asOf, event rankings-published, data
    Stream-->>Client: keep-alive comment every 20 seconds
    Stream-->>Client: Complete after 13.5 to 15 minutes or on host stop
```

A stream opens its queue before it reads the list, then compares each notice with what the client already has, so a publication that commits while a client connects is neither missed nor sent twice. Until the watcher's first read succeeds, a new stream waits at most one poll interval, never more than 10 seconds, then answers 503 with `Retry-After: 30` and gives its slot back. When nothing is replayed, the opening frame carries the newest date as its `id`, so a client that has seen no event still reconnects with `Last-Event-ID`. Each instance holds at most 1,000 streams (`Repositories:Live:MaxConnections`); a stream ends up to 10% before its 15-minute lifetime, at random, so reconnects do not arrive together. The 20-second heartbeat keeps the connection inside Cloudflare's 125-second proxy read timeout. The web app reaches the stream through its BFF route, `GET /api/live/rankings`, described above.

### GitHub sign-in and BFF token issuance

The sign-in form posts to the BFF route `/auth/github`. The BFF makes the state, nonce and PKCE verifier, keeps them in the session store, gives the browser only a transaction ID in the `__Host-av-auth` cookie (10 minutes) and sends it to `/v1/connect/authorize` with PKCE `S256`. The API redirects through OpenIddict's GitHub client (requesting zero scopes), links the user by numeric GitHub ID in the `identity` schema, sets the API-origin `__Host-ariadnev-signin` cookie, and returns an authorization code to the BFF callback. At `/auth/callback` the BFF takes the pending sign-in once, checks `state` and `iss`, exchanges the code server-to-server for an encrypted access token, signed ID token and rotating refresh token, validates the ID token and calls `GET /v1/me` with `Authorization: Bearer` (if that call fails, it takes the user summary from the ID token). It then creates the session, sets `__Host-av-session`, clears `__Host-av-auth` and redirects to the return path (`/home` by default). A failure returns to `/sign-in` with the BFF's own error code.

```mermaid
sequenceDiagram
    accTitle: GitHub sign-in and token issuance through OpenIddict
    accDescr: The browser signs in via the BFF, the API OpenIddict server and GitHub. The BFF keeps the pending sign-in in its session store, exchanges the authorization code server-to-server, calls the current-user endpoint with a bearer token and creates the session, and the browser receives only a session cookie.
    participant Browser as Browser
    participant Bff as Web BFF (ariadnev-feed-web)
    participant Store as Session store · Durable Object
    participant Api as API · OpenIddict (/v1/connect/*)
    participant GitHub as GitHub OAuth (or local stand-in)
    participant Pg as PostgreSQL (identity schema)
    Browser->>Bff: Start sign-in (POST /auth/github)
    Bff->>Store: Store state, nonce, PKCE verifier, return path
    Bff-->>Browser: 302 /v1/connect/authorize (PKCE S256) + Set-Cookie __Host-av-auth
    Browser->>Api: GET /v1/connect/authorize
    Api-->>Browser: 302 GitHub authorize (no scopes)
    Browser->>GitHub: Approve sign-in
    GitHub-->>Browser: 302 /v1/connect/github/callback?code&state
    Browser->>Api: GET /v1/connect/github/callback
    Api->>GitHub: Exchange code + read public profile
    Api->>Pg: Link numeric GitHub ID in identity schema
    Api-->>Browser: 302 /v1/connect/authorize + Set-Cookie __Host-ariadnev-signin
    Browser->>Api: GET /v1/connect/authorize (with sign-in cookie)
    Api-->>Browser: 302 /auth/callback?code&state
    Browser->>Bff: GET /auth/callback?code&state
    Bff->>Store: Take the pending sign-in (read once)
    Bff->>Bff: Check state and iss
    Bff->>Api: POST /v1/connect/token (Basic auth + PKCE verifier)
    Api-->>Bff: 200 access_token (JWE) + id_token (RS256) + refresh_token
    Bff->>Bff: Validate the ID token
    Bff->>Api: GET /v1/me (Authorization: Bearer)
    Api-->>Bff: 200 CurrentUser (HAL-FORMS, private no-store)
    Bff->>Store: Create the session (tokens, user summary, CSRF token)
    Bff-->>Browser: 302 return path + Set-Cookie __Host-av-session, clear __Host-av-auth
```

## API contract changes

Backend owns the generated OpenAPI 3.1 file. Frontend takes the contract from the merged backend revision, records its origin and digest, and regenerates its client. This gives each frontend change a traceable contract even when the working trees have unrelated edits. See [ADR 0010](../adr/0010-use-hal-forms-and-openapi.md) and the [frontend scaffold](../../plans/261122-1512-foundation-scaffold-and-governance/phase-04-frontend-scaffold.md).

```mermaid
sequenceDiagram
    accTitle: API contract changes across repositories
    accDescr: Backend publishes a verified contract on develop. Frontend syncs that revision, regenerates its client and verifies the result.
    participant BE as Backend PR
    participant CI as Backend CI
    participant Develop as Backend develop
    participant FE as Frontend PR
    participant WebCI as Frontend CI
    BE->>CI: Build and generate api/openapi/v1.json
    CI->>CI: Check diff and run oasdiff
    CI-->>BE: Report contract checks
    BE->>Develop: Merge backend change
    FE->>Develop: Fetch merged contract with api:sync
    FE->>FE: Record source and run Orval
    FE->>WebCI: Submit contract and generated client
    WebCI->>WebCI: Check source hash and regeneration
```
