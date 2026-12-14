---
source: docs/architecture/overview.md
source_sha256: c7be96e4de1a7a48180e7a7a5bb5a6a96b12766cbd0d235edd43290206bccbd7
---

# Tổng quan kiến trúc

Đây là kiến trúc đã thống nhất cho nền móng và những giai đoạn phát triển tiếp theo. [Lộ trình](../roadmap/roadmap.md) xác định thời điểm làm từng phần sản phẩm.

## Bối cảnh hệ thống

Trình duyệt nhận trang render phía máy chủ từ Cloudflare Workers. Lệnh gọi API của ứng dụng web đi qua BFF trên Workers ([Ứng dụng web và BFF](#ứng-dụng-web-và-bff)). Hai host .NET dùng chung PostgreSQL, gọi trực tiếp qua gRPC và chuyển sự kiện qua RabbitMQ. Aspire khởi động các dịch vụ local, gồm bộ Grafana (local, hoặc nội bộ trên máy production) nhận telemetry. Xem [ADR 0006](../adr/0006-share-clean-architecture-layers.md), [ADR 0013](../adr/0013-use-aspire-for-local-development.md), [ADR 0014](../adr/0014-use-tanstack-start-workers-bff.md) và [ADR 0034](../adr/0034-host-ariadnevfeed-on-asus.md).

```mermaid
flowchart TD
    accTitle: Bối cảnh hệ thống AriadnevFeed
    accDescr: Trình duyệt dùng Cloudflare Workers. API và Ingestion dùng các dịch vụ chung và gửi telemetry về bộ Grafana (local, hoặc nội bộ trên máy production).
    Browser["Trình duyệt"] -->|"HTTPS"| Workers["Cloudflare Workers · SSR / BFF"]
    Workers -->|"HTTPS · HAL-FORMS"| Api["API .NET"]
    Api -->|"gRPC"| Ingestion["Ingestion .NET"]
    Api -->|"Phát"| Broker["RabbitMQ"]
    Broker -->|"Giao"| Ingestion
    Api --> Pg["PostgreSQL"]
    Ingestion --> Pg
    Api --> Cache["Valkey"]
    Ingestion --> Cache
    Api -->|"OTLP"| Grafana["Bộ Grafana (local, hoặc nội bộ trên máy production)"]
    Ingestion -->|"OTLP"| Grafana
```

## Runtime production

Trong phương án production trên máy ASUS của chủ dự án ([ADR 0034](../adr/0034-host-ariadnevfeed-on-asus.md)), toàn bộ lưu lượng API công khai (`feed-api.ariadnev.com`) đi qua Cloudflare Tunnel kết cuối tại `cloudflared` (`10.130.250.10`), rồi chuyển tới `api:8080` (`10.130.250.20`). Các dải mạng cố định nằm trong `10.130.224.0/19` ([ADR 0036](../adr/0036-move-the-feed-subnets-out-of-the-docker-address-pool.md)). Một bảng nftables riêng (`inet ariadnev_feed`, do `ariadnev-feed-firewall.service` nạp) lọc lưu lượng từ các bridge của feed: máy chủ chỉ nhận DNS qua UDP tại `172.17.0.1:53` và gói trả lời cho kết nối Grafana trên loopback; chuyển tiếp tới địa chỉ riêng, LAN, Tailscale (`100.64.0.0/10`) và link-local (`169.254.0.0/16`) bị chặn. Lưu lượng công khai đi ra chỉ gồm TCP 443, cùng TCP và UDP 7844 cho tunnel connector. Các volume đặt tên lưu trữ dữ liệu PostgreSQL, RabbitMQ và telemetry; các timer người dùng systemd chạy sao lưu hằng đêm, kiểm thử khôi phục hằng tuần và kiểm tra bảo mật máy chủ.

```mermaid
flowchart TD
    accTitle: Runtime production trên ASUS sau Cloudflare Tunnel
    accDescr: Lưu lượng HTTPS công khai đi qua biên Cloudflare vào cloudflared trong mạng edge tới .NET API, rồi giao tiếp với Ingestion, Postgres, RabbitMQ, Valkey và otel-lgtm qua các mạng internal và egress dưới các luật tường lửa máy chủ cùng các volume bền vững và timer sao lưu systemd.
    Internet["Internet / Workers BFF"] -->|"HTTPS (feed-api.ariadnev.com)"| CfEdge["Biên Cloudflare (bỏ qua cache + chuyển hướng HTTPS)"]
    subgraph Edge["Mạng: edge (10.130.250.0/24)"]
        Cf["cloudflared (10.130.250.10)"] -->|"HTTP api:8080"| ProdApi["AriadnevFeed.Api (10.130.250.20)"]
    end
    CfEdge <-->|"Cloudflare Tunnel đi ra"| Cf
    subgraph Data["Mạng: data (10.130.251.0/24, nội bộ, không egress)"]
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
    subgraph Egress["Mạng: egress (10.130.252.0/24)"]
        ProdIng --> EgressGw["Đường ra qua AddressGuard"]
    end
    PublicWeb["Internet công khai"]
    EgressGw -->|"Nguồn RSS đã duyệt"| PublicWeb
    subgraph Ops["Mạng: ops (10.130.253.0/24)"]
        ProdOtel --> OpsLoop["Điểm nghe Grafana loopback"]
    end
    GrafanaOp["Grafana cho người vận hành trên máy"]
    OpsLoop -->|"Chỉ loopback 127.0.0.1:13000"| GrafanaOp
    subgraph Volumes["Volume đặt tên và timer người dùng systemd"]
        ProdPg --- VolPg[("pg-data")]
        ProdRmq --- VolRmq[("rabbitmq-data")]
        ProdOtel --- VolOtel[("lgtm-data")]
        Timers["Timer người dùng systemd: sao lưu hằng đêm, kiểm thử khôi phục và rà soát máy hằng tuần"] --> VolPg
    end
    Blocked["LAN / Tailnet / Link-local"]
    Edge -->|"Ranh giới tường lửa (chặn 10.130.224.0/19 tới LAN/tailnet/link-local)"| Blocked
    Egress -->|"Ranh giới tường lửa (chặn 10.130.224.0/19 tới LAN/tailnet/link-local)"| Blocked
```

## Ứng dụng web và BFF

Frontend là ứng dụng TanStack Start render phía máy chủ cho Cloudflare Workers. Màn hình gọi server function, và chỉ máy chủ gọi backend, qua client sinh từ hợp đồng OpenAPI đã commit. Server function trả về view model, không bao giờ trả access token, refresh token hay ID token. Trình duyệt chỉ tự truy cập origin của API bằng điều hướng cấp trang khi đăng nhập và đăng xuất. Xem [ADR 0014](../adr/0014-use-tanstack-start-workers-bff.md) và [ADR 0023](../adr/0023-store-bff-sessions-in-durable-objects.md).

**Kho phiên.** Mỗi mã phiên có một Durable Object riêng dùng SQLite, giữ token, thông tin tóm tắt người dùng và token CSRF. Trình duyệt chỉ giữ mã phiên trong cookie `__Host-av-session` (`HttpOnly`, `Secure`, `SameSite=Lax`, `Path=/`). Phiên kết thúc sau 14 ngày không dùng hoặc tối đa 30 ngày. Cùng kho đó giữ mỗi lần đăng nhập đang dở (state, nonce, PKCE verifier và đường dẫn quay về), chỉ được đọc một lần và hết hạn sau 10 phút. Object xếp tuần tự việc làm mới token, nên các request đồng thời chỉ đổi refresh token một lần; chỉ `invalid_grant` mới kết thúc phiên. Request thay đổi trạng thái phải qua kiểm tra origin và mang token CSRF của phiên; bước bắt đầu đăng nhập (`POST /auth/github`) chỉ cần kiểm tra origin. Khi đăng xuất, BFF thử thu hồi refresh token, rồi huỷ phiên và xoá cookie kể cả khi thu hồi thất bại.

**Tính năng khả dụng.** Một tính năng phụ thuộc API được bật khi tài nguyên gốc (`GET /v1`) có link relation của nó. Một số tên relation mới chỉ là dự kiến vì backend chưa công bố; `src/lib/api/features.ts` trong frontend đánh dấu chúng. Đăng nhập còn cần `OIDC_ISSUER`, `OIDC_CLIENT_ID` và tài liệu discovery trả lời tại một link cùng origin với issuer. Với mỗi tính năng, máy chủ báo `available`, `unavailable` hoặc `unreachable`; khi chưa cấu hình URL gốc của API, mọi tính năng là `unavailable`. Máy chủ giữ tài liệu gốc ẩn danh trong bộ nhớ 60 giây, và request mang token không bao giờ dùng bản đó.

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

Hai host .NET dùng chung một database PostgreSQL chia thành năm schema thuộc quyền sở hữu của từng module (`platform`, `ingestion`, `feed`, `identity` và `repositories`), mỗi schema có `IModuleDbContext` và bảng `<schema>.__ef_migrations` riêng. `ModuleConnection` theo phạm vi và `UnitOfWork` đưa mọi `DbContext` của module vào cùng một transaction PostgreSQL để thay đổi trạng thái và ghi outbox/inbox commit nguyên tử. `Feed` chỉ cập nhật mô hình đọc từ sự kiện `ingestion.feed-entry-discovered.v1` và không bao giờ đọc trực tiếp schema `ingestion`. `Repositories` giữ phần lưu trữ cho bảng xếp hạng tăng trưởng repository (repository được theo dõi, tên cũ, snapshot sao phân vùng theo tháng, các lần chạy job, lần xếp hạng, dòng xếp hạng và lần công bố); chưa job hay endpoint nào dùng đến, và nó không chia sẻ kiểu nào với các module tính năng khác ([ADR 0037](../adr/0037-collect-star-snapshots-and-rank-repositories.md)). Xem [ADR 0026](../adr/0026-ingest-feeds-through-module-schemas-and-the-outbox.md), [ADR 0027](../adr/0027-issue-tokens-to-the-bff-through-openiddict.md) và [bằng chứng lát cắt Giai đoạn 1A](../roadmap/evidence/backend-first-slice-evidence.md).

```mermaid
flowchart LR
    accTitle: Các module, host backend và schema PostgreSQL
    accDescr: Host API nạp Platform, Feed, Identity và Repositories. Host Ingestion nạp Platform kèm nhắn tin, Ingestion, Feed kèm consumer inbox và Repositories. Mỗi module sở hữu một schema trong PostgreSQL.
    subgraph Hosts["Các host backend"]
        ApiHost["AriadnevFeed.Api"]
        IngHost["AriadnevFeed.Ingestion"]
    end
    subgraph Modules["Các module"]
        PlatformMod["Platform · Outbox, Inbox, UnitOfWork"]
        IngestionMod["Ingestion · Poller, AddressGuard, Parser"]
        FeedMod["Feed · Mô hình đọc, Truy vấn, Processor"]
        IdentityMod["Identity · ASP.NET Identity, OpenIddict"]
        RepositoriesMod["Repositories · Lưu trữ snapshot và xếp hạng"]
    end
    subgraph Postgres["PostgreSQL (database platform)"]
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

Form đăng nhập gửi POST tới route `/auth/github` của BFF. BFF tạo state, nonce và PKCE verifier, giữ chúng trong kho phiên, chỉ đưa cho trình duyệt một mã giao dịch trong cookie `__Host-av-auth` (10 phút) rồi chuyển nó tới `/v1/connect/authorize` kèm PKCE `S256`. API chuyển hướng qua OpenIddict GitHub client (không yêu cầu scope), liên kết người dùng bằng mã số GitHub trong schema `identity`, đặt cookie `__Host-ariadnev-signin` trên origin API và trả authorization code về callback của BFF. Tại `/auth/callback`, BFF lấy lần đăng nhập đang dở đúng một lần, kiểm `state` và `iss`, đổi code từ máy chủ sang máy chủ để lấy access token mã hoá, ID token đã ký và refresh token xoay vòng, xác minh ID token rồi gọi `GET /v1/me` với `Authorization: Bearer` (nếu lời gọi này lỗi, BFF lấy thông tin tóm tắt người dùng từ ID token). Sau đó BFF tạo phiên, đặt `__Host-av-session`, xoá `__Host-av-auth` và chuyển hướng tới đường dẫn quay về (mặc định `/home`). Khi thất bại, trình duyệt quay về `/sign-in` kèm mã lỗi của riêng BFF.

```mermaid
sequenceDiagram
    accTitle: Đăng nhập GitHub và cấp token qua OpenIddict
    accDescr: Trình duyệt đăng nhập qua BFF, máy chủ OpenIddict của API và GitHub. BFF giữ lần đăng nhập đang dở trong kho phiên, đổi authorization code phía máy chủ, gọi endpoint người dùng hiện tại bằng bearer token rồi tạo phiên; trình duyệt chỉ nhận cookie phiên.
    participant Browser as Trình duyệt
    participant Bff as Web BFF (ariadnev-feed-web)
    participant Store as Kho phiên · Durable Object
    participant Api as API · OpenIddict (/v1/connect/*)
    participant GitHub as GitHub OAuth (hoặc stand-in local)
    participant Pg as PostgreSQL (schema identity)
    Browser->>Bff: Bắt đầu đăng nhập (POST /auth/github)
    Bff->>Store: Lưu state, nonce, PKCE verifier, đường dẫn quay về
    Bff-->>Browser: 302 /v1/connect/authorize (PKCE S256) + Set-Cookie __Host-av-auth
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
    Bff->>Store: Lấy lần đăng nhập đang dở (đọc một lần)
    Bff->>Bff: Kiểm state và iss
    Bff->>Api: POST /v1/connect/token (Basic auth + PKCE verifier)
    Api-->>Bff: 200 access_token (JWE) + id_token (RS256) + refresh_token
    Bff->>Bff: Xác minh ID token
    Bff->>Api: GET /v1/me (Authorization: Bearer)
    Api-->>Bff: 200 CurrentUser (HAL-FORMS, private no-store)
    Bff->>Store: Tạo phiên (token, tóm tắt người dùng, token CSRF)
    Bff-->>Browser: 302 đường dẫn quay về + Set-Cookie __Host-av-session, xoá __Host-av-auth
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
