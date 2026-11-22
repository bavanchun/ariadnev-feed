# Architecture overview

This is the agreed architecture for the foundation and the stages that build on it. The [roadmap](../roadmap/roadmap.md) identifies when each product surface enters scope.

## System context

The browser receives server-rendered pages from Cloudflare Workers. Authenticated API calls go through the BFF once it is introduced. The two .NET hosts share PostgreSQL and use gRPC for direct calls and RabbitMQ for events. Aspire starts the local services, including the Grafana stack that receives telemetry. See [ADR 0006](../adr/0006-share-clean-architecture-layers.md), [ADR 0013](../adr/0013-use-aspire-for-local-development.md) and [ADR 0014](../adr/0014-use-tanstack-start-workers-bff.md).

```mermaid
flowchart TD
    accTitle: AriadnevFeed system context
    accDescr: The browser uses Cloudflare Workers. The API and Ingestion use shared services and send telemetry to the local Grafana stack.
    Browser["Browser"] -->|"HTTPS"| Workers["Cloudflare Workers · SSR / BFF"]
    Workers -->|"HTTPS · HAL-FORMS"| Api[".NET API"]
    Api -->|"gRPC"| Ingestion[".NET Ingestion"]
    Api -->|"Publish"| Broker["RabbitMQ"]
    Broker -->|"Deliver"| Ingestion
    Api --> Pg["PostgreSQL"]
    Ingestion --> Pg
    Api --> Cache["Valkey"]
    Ingestion --> Cache
    Api -->|"OTLP"| Grafana["Local Grafana stack"]
    Ingestion -->|"OTLP"| Grafana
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
