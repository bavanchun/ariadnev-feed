# Architecture overview

This is the agreed architecture for the foundation and the stages that build on it. The [roadmap](../roadmap/roadmap.md) identifies when each product surface enters scope.

## System context

The browser receives server-rendered pages from Cloudflare Workers. Authenticated API calls go through the BFF once it is introduced. The two .NET hosts share PostgreSQL and use gRPC for direct calls and RabbitMQ for events. Aspire starts the local services, including the Grafana stack (local, or internal on the production host) that receives telemetry. See [ADR 0006](../adr/0006-share-clean-architecture-layers.md), [ADR 0013](../adr/0013-use-aspire-for-local-development.md), [ADR 0014](../adr/0014-use-tanstack-start-workers-bff.md) and [ADR 0032](../adr/0032-host-the-backend-on-the-owners-machine.md).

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

In production on the owner's HP machine ([ADR 0032](../adr/0032-host-the-backend-on-the-owners-machine.md)), all inbound public API traffic (`feed-api.ariadnev.com`) arrives through a Cloudflare Tunnel terminating on `cloudflared` (`172.30.250.10`), which forwards to `api:8080` (`172.30.250.20`). Fixed stack subnets inside `172.30.224.0/19` permit host DNS (`172.17.0.1:53`) while `ufw route deny` rules and `ariadnev-container-tailnet-drop.service` block container egress to the LAN (`192.168.0.0/16`), `10.0.0.0/8`, Tailscale (`100.64.0.0/10`), and link-local (`169.254.0.0/16`). Named volumes store PostgreSQL, RabbitMQ, and telemetry data; systemd user timers run nightly backups, weekly restore verification, and host security audits.

```mermaid
flowchart TD
    accTitle: Production runtime on HP behind Cloudflare Tunnel
    accDescr: Public HTTPS traffic crosses Cloudflare edge through cloudflared inside the edge subnet to the .NET API, connecting across isolated internal data and egress subnets under host egress firewall rules alongside persistent volumes and systemd backup timers.
    Internet["Internet / Workers BFF"] -->|"HTTPS (feed-api.ariadnev.com)"| CfEdge["Cloudflare edge (cache bypass + HTTPS redirect)"]
    subgraph Edge["Network: edge (172.30.250.0/24)"]
        Cf["cloudflared (172.30.250.10)"] -->|"HTTP api:8080"| ProdApi["AriadnevFeed.Api (172.30.250.20)"]
    end
    CfEdge <-->|"Outbound Cloudflare Tunnel"| Cf
    subgraph Data["Network: data (172.30.251.0/24, internal, no egress)"]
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
    subgraph Egress["Network: egress (172.30.252.0/24)"]
        ProdIng --> EgressGw["Egress via AddressGuard"]
    end
    PublicWeb["Public Internet"]
    EgressGw -->|"Approved RSS feeds"| PublicWeb
    subgraph Ops["Network: ops (172.30.253.0/24)"]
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
    Edge -->|"Firewall boundary (172.30.224.0/19 DENY LAN/tailnet/link-local)"| Blocked
    Egress -->|"Firewall boundary (172.30.224.0/19 DENY LAN/tailnet/link-local)"| Blocked
```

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

Both .NET hosts share one PostgreSQL database partitioned into four module-owned schemas (`platform`, `ingestion`, `feed`, and `identity`), each with its own `IModuleDbContext` and `<schema>.__ef_migrations` table. A scoped `ModuleConnection` and `UnitOfWork` enlist every resolved module `DbContext` into a single PostgreSQL transaction so state changes and outbox/inbox writes commit atomically. `Feed` updates its read model only from `ingestion.feed-entry-discovered.v1` events and never reads the `ingestion` schema directly. See [ADR 0026](../adr/0026-ingest-feeds-through-module-schemas-and-the-outbox.md), [ADR 0027](../adr/0027-issue-tokens-to-the-bff-through-openiddict.md), and the [Stage 1A slice evidence](../../plans/261123-1302-backend-first-slice-and-github-sign-in/reports/slice-evidence.md).

```mermaid
flowchart LR
    accTitle: Backend modules, hosts and PostgreSQL schemas
    accDescr: The API host loads Platform, Feed and Identity. The Ingestion host loads Platform with messaging, Ingestion and Feed with its inbox consumer. Each module owns one schema in PostgreSQL.
    subgraph Hosts["Backend hosts"]
        ApiHost["AriadnevFeed.Api"]
        IngHost["AriadnevFeed.Ingestion"]
    end
    subgraph Modules["Modules"]
        PlatformMod["Platform · Outbox, Inbox, UnitOfWork"]
        IngestionMod["Ingestion · Poller, AddressGuard, Parser"]
        FeedMod["Feed · Read model, Queries, Processor"]
        IdentityMod["Identity · ASP.NET Identity, OpenIddict"]
    end
    subgraph Postgres["PostgreSQL (platform database)"]
        PlatformSchema[("schema: platform")]
        IngestionSchema[("schema: ingestion")]
        FeedSchema[("schema: feed")]
        IdentitySchema[("schema: identity")]
    end
    ApiHost --> PlatformMod
    ApiHost --> FeedMod
    ApiHost --> IdentityMod
    IngHost --> PlatformMod
    IngHost --> IngestionMod
    IngHost --> FeedMod
    PlatformMod --> PlatformSchema
    IngestionMod --> IngestionSchema
    FeedMod --> FeedSchema
    IdentityMod --> IdentitySchema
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

### GitHub sign-in and BFF token issuance

The browser navigates through the BFF to `/v1/connect/authorize` with PKCE `S256`. The API redirects through OpenIddict's GitHub client (requesting zero scopes), links the user by numeric GitHub ID in the `identity` schema, sets the API-origin `__Host-ariadnev-signin` cookie, and returns an authorization code to the BFF callback. The BFF exchanges the code server-to-server for an encrypted access token, signed ID token, and rotating refresh token, then calls `GET /v1/me` with `Authorization: Bearer`.

```mermaid
sequenceDiagram
    accTitle: GitHub sign-in and token issuance through OpenIddict
    accDescr: The browser signs in via the BFF, the API OpenIddict server and GitHub. The BFF exchanges the authorization code server-to-server and calls the current-user endpoint with a bearer token.
    participant Browser as Browser
    participant Bff as Web BFF (ariadnev-feed-web)
    participant Api as API · OpenIddict (/v1/connect/*)
    participant GitHub as GitHub OAuth (or local stand-in)
    participant Pg as PostgreSQL (identity schema)
    Browser->>Bff: Start sign-in
    Bff-->>Browser: 302 /v1/connect/authorize (PKCE S256)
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
    Bff->>Api: POST /v1/connect/token (Basic auth + PKCE verifier)
    Api-->>Bff: 200 access_token (JWE) + id_token (RS256) + refresh_token
    Bff->>Api: GET /v1/me (Authorization: Bearer)
    Api-->>Bff: 200 CurrentUser (HAL-FORMS, private no-store)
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
