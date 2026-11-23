---
source: docs/architecture/overview.md
source_sha256: 0e42fe97895eb5d528b89b6850f15bea1519275e7df6568528a3710654f74dbc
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
