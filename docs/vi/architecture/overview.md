---
source: docs/architecture/overview.md
source_sha256: 270faa254c085580480d1daa6dfd499d33357ec2898c1a7351ec3ce9669c4fcc
---

# Tổng quan kiến trúc

Đây là kiến trúc đã thống nhất cho nền móng và những giai đoạn phát triển tiếp theo. [Lộ trình](../roadmap/roadmap.md) xác định thời điểm làm từng phần sản phẩm.

## Bối cảnh hệ thống

Trình duyệt nhận trang render phía máy chủ từ Cloudflare Workers. Lệnh gọi API có xác thực đi qua BFF khi BFF được triển khai. Hai host .NET dùng chung PostgreSQL, gọi trực tiếp qua gRPC và chuyển sự kiện qua RabbitMQ. Aspire khởi động các dịch vụ local, gồm bộ Grafana nhận telemetry. Xem [ADR 0006](../adr/0006-share-clean-architecture-layers.md), [ADR 0013](../adr/0013-use-aspire-for-local-development.md) và [ADR 0014](../adr/0014-use-tanstack-start-workers-bff.md).

```mermaid
flowchart TD
    accTitle: Bối cảnh hệ thống AriadnevFeed
    accDescr: Trình duyệt dùng Cloudflare Workers. API và Ingestion dùng các dịch vụ chung và gửi telemetry về bộ Grafana local.
    Browser["Trình duyệt"] -->|"HTTPS"| Workers["Cloudflare Workers · SSR / BFF"]
    Workers -->|"HTTPS · HAL-FORMS"| Api["API .NET"]
    Api -->|"gRPC"| Ingestion["Ingestion .NET"]
    Api -->|"Phát"| Broker["RabbitMQ"]
    Broker -->|"Giao"| Ingestion
    Api --> Pg["PostgreSQL"]
    Ingestion --> Pg
    Api --> Cache["Valkey"]
    Ingestion --> Cache
    Api -->|"OTLP"| Grafana["Bộ Grafana local"]
    Ingestion -->|"OTLP"| Grafana
```

## Hướng phụ thuộc giữa các project backend

Mũi tên đi từ project sử dụng tới project mà nó phụ thuộc. Hai host dùng chung các tầng và sử dụng mã protobuf sinh sẵn ở ranh giới giao tiếp. Domain không phụ thuộc project nào. AppHost đăng ký host theo đường dẫn bằng `AddDotnetProject`. Mũi tên nét đứt biểu diễn việc điều phối local. Xem [ADR 0006](../adr/0006-share-clean-architecture-layers.md) và [kế hoạch khung backend](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-03-backend-scaffold.md).

```mermaid
flowchart TD
    accTitle: Hướng phụ thuộc giữa các project backend
    accDescr: Hai host phụ thuộc Application, Infrastructure, Contracts và ServiceDefaults. Các tầng chung phụ thuộc theo hướng về Domain.
    AppHost["AppHost"] -.->|"Đăng ký theo đường dẫn"| Api["Api"]
    AppHost -.->|"Đăng ký theo đường dẫn"| Ingestion["Ingestion"]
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

## Các module và schema

Hai host .NET dùng chung một database PostgreSQL chia thành bốn schema thuộc quyền sở hữu của từng module (`platform`, `ingestion`, `feed` và `identity`), mỗi schema có `IModuleDbContext` và bảng `<schema>.__ef_migrations` riêng. `ModuleConnection` theo phạm vi và `UnitOfWork` đưa mọi `DbContext` của module vào cùng một transaction PostgreSQL để thay đổi trạng thái và ghi outbox/inbox commit nguyên tử. `Feed` chỉ cập nhật mô hình đọc từ sự kiện `ingestion.feed-entry-discovered.v1` và không bao giờ đọc trực tiếp schema `ingestion`. Xem [ADR 0026](../adr/0026-ingest-feeds-through-module-schemas-and-the-outbox.md), [ADR 0027](../adr/0027-issue-tokens-to-the-bff-through-openiddict.md) và [bằng chứng lát cắt Giai đoạn 1A](../../../plans/261123-1302-backend-first-slice-and-github-sign-in/reports/slice-evidence.md).

```mermaid
flowchart LR
    accTitle: Các module, host backend và schema PostgreSQL
    accDescr: Host API nạp Platform, Feed và Identity. Host Ingestion nạp Platform kèm nhắn tin, Ingestion và Feed kèm consumer inbox. Mỗi module sở hữu một schema trong PostgreSQL.
    subgraph Hosts["Các host backend"]
        ApiHost["AriadnevFeed.Api"]
        IngHost["AriadnevFeed.Ingestion"]
    end
    subgraph Modules["Các module"]
        PlatformMod["Platform · Outbox, Inbox, UnitOfWork"]
        IngestionMod["Ingestion · Poller, AddressGuard, Parser"]
        FeedMod["Feed · Mô hình đọc, Truy vấn, Processor"]
        IdentityMod["Identity · ASP.NET Identity, OpenIddict"]
    end
    subgraph Postgres["PostgreSQL (database platform)"]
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

### Luồng thu thập RSS tới API HAL-FORMS

`SourcePollingService` giành quyền xử lý nguồn đến hạn bằng `FOR UPDATE SKIP LOCKED`, tải HTTP bên ngoài transaction qua `AddressGuard`, ghi `ingestion.seen_entries` và `platform.outbox_messages` (kèm `trace_parent` và `trace_state` W3C) trong một transaction, phát có confirms sang `platform.events`, rồi chiếu sang `feed.items` trong transaction inbox idempotent. Client đọc mô hình chiếu qua `GET /v1/feed/items` và `GET /v1/feed/items/{id}` với cursor keyset mờ và ETag mạnh.

```mermaid
sequenceDiagram
    accTitle: Luồng thu thập RSS qua outbox và RabbitMQ tới API HAL-FORMS
    accDescr: Ingestion quét feed đã duyệt ngoài transaction, ghi seen entries và outbox nguyên tử, phát lên RabbitMQ kèm ngữ cảnh trace, tiêu thụ vào schema feed và phục vụ qua API.
    participant Poller as Ingestion · SourcePollingService
    participant FeedSrc as Nguồn RSS đã duyệt
    participant Pg as PostgreSQL (ingestion · platform · feed)
    participant Pub as OutboxPublisher
    participant Broker as RabbitMQ (platform.events)
    participant Inbox as InboxConsumer · FeedEntryDiscoveredProcessor
    participant Api as API · /v1/feed/items
    Poller->>Pg: Giành nguồn đến hạn (FOR UPDATE SKIP LOCKED)
    Poller->>FeedSrc: GET có điều kiện qua AddressGuard (ngoài tx)
    FeedSrc-->>Poller: 200 RSS/Atom XML (<= 2 MiB)
    Poller->>Pg: Một tx UnitOfWork: ingestion.seen_entries + platform.outbox_messages (trace_parent)
    Pub->>Pg: Lấy các dòng outbox chưa phát
    Pub->>Broker: Phát có confirms (send platform.events)
    Pub->>Pg: Đánh dấu published_at
    Broker->>Inbox: Giao tin (process platform.events)
    Inbox->>Pg: Một tx UnitOfWork: platform.inbox_messages + feed.sources + feed.items
    Inbox-->>Broker: BasicAck
    Api->>Pg: Truy vấn keyset trên feed.items (IX_items_listed_at_id)
    Api-->>Api: Tuần tự hoá HAL-FORMS/HAL + ETag mạnh + Cache-Control
```

### Đăng nhập GitHub và cấp token cho BFF

Trình duyệt đi qua BFF tới `/v1/connect/authorize` kèm PKCE `S256`. API chuyển hướng qua OpenIddict GitHub client (không yêu cầu scope), liên kết người dùng bằng mã số GitHub trong schema `identity`, đặt cookie `__Host-ariadnev-signin` trên origin API và trả authorization code về callback của BFF. BFF đổi code từ máy chủ sang máy chủ để lấy access token mã hoá, ID token đã ký và refresh token xoay vòng, rồi gọi `GET /v1/me` với `Authorization: Bearer`.

```mermaid
sequenceDiagram
    accTitle: Đăng nhập GitHub và cấp token qua OpenIddict
    accDescr: Trình duyệt đăng nhập qua BFF, máy chủ OpenIddict của API và GitHub. BFF đổi authorization code phía máy chủ và gọi endpoint người dùng hiện tại bằng bearer token.
    participant Browser as Trình duyệt
    participant Bff as Web BFF (ariadnev-feed-web)
    participant Api as API · OpenIddict (/v1/connect/*)
    participant GitHub as GitHub OAuth (hoặc stand-in local)
    participant Pg as PostgreSQL (schema identity)
    Browser->>Bff: Bắt đầu đăng nhập
    Bff-->>Browser: 302 /v1/connect/authorize (PKCE S256)
    Browser->>Api: GET /v1/connect/authorize
    Api-->>Browser: 302 GitHub authorize (không scope)
    Browser->>GitHub: Xác nhận đăng nhập
    GitHub-->>Browser: 302 /v1/connect/github/callback?code&state
    Browser->>Api: GET /v1/connect/github/callback
    Api->>GitHub: Đổi code + đọc hồ sơ công khai
    Api->>Pg: Liên kết mã số GitHub trong schema identity
    Api-->>Browser: 302 /v1/connect/authorize + Set-Cookie __Host-ariadnev-signin
    Browser->>Api: GET /v1/connect/authorize (kèm cookie đăng nhập)
    Api-->>Browser: 302 /auth/callback?code&state
    Browser->>Bff: GET /auth/callback?code&state
    Bff->>Api: POST /v1/connect/token (Basic auth + PKCE verifier)
    Api-->>Bff: 200 access_token (JWE) + id_token (RS256) + refresh_token
    Bff->>Api: GET /v1/me (Authorization: Bearer)
    Api-->>Bff: 200 CurrentUser (HAL-FORMS, private no-store)
```

## Thay đổi hợp đồng API

Backend sở hữu tệp OpenAPI 3.1 đã sinh. Frontend lấy hợp đồng từ commit backend đã merge, ghi nguồn và mã băm rồi sinh lại client. Nhờ vậy truy được nguồn hợp đồng của từng thay đổi frontend, kể cả khi cây làm việc có sửa đổi khác. Xem [ADR 0010](../adr/0010-use-hal-forms-and-openapi.md) và [kế hoạch khung frontend](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-04-frontend-scaffold.md).

```mermaid
sequenceDiagram
    accTitle: Thay đổi hợp đồng API giữa các repo
    accDescr: Backend đưa hợp đồng đã kiểm lên develop. Frontend đồng bộ bản đó, sinh lại client và kiểm kết quả.
    participant BE as PR backend
    participant CI as CI backend
    participant Develop as develop của backend
    participant FE as PR frontend
    participant WebCI as CI frontend
    BE->>CI: Build và sinh api/openapi/v1.json
    CI->>CI: Kiểm diff và chạy oasdiff
    CI-->>BE: Báo kết quả kiểm hợp đồng
    BE->>Develop: Merge thay đổi backend
    FE->>Develop: Lấy hợp đồng đã merge bằng api:sync
    FE->>FE: Ghi nguồn và chạy Orval
    FE->>WebCI: Gửi hợp đồng và client đã sinh
    WebCI->>WebCI: Kiểm mã băm nguồn và kết quả sinh lại
```
