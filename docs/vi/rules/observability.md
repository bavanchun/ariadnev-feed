---
source: docs/rules/observability.md
source_sha256: 7a204ce0a21bc6189291fb781df08c92141b1724bd2ccc45b7762f85f9481afe
---
# Luật quan sát hệ thống

Nhóm OBS. Áp dụng cho repo `backend`.

| Mã | Luật | Lý do | Cưỡng chế bằng |
|---|---|---|---|
| OBS-01 | Xuất trace, metric và log qua OTLP. | Một giao thức nuôi cả bộ Grafana và cho phép đổi backend về sau. | Project `ServiceDefaults` (`AddSource("AriadnevFeed.*")`, `AddMeter("AriadnevFeed.*")`); chạy AppHost. |
| OBS-02 | Ghi log qua `ILogger`. Không bao giờ ghi dữ liệu cá nhân hay secret vào dòng log. | Log đi tới những nơi kiểm soát truy cập yếu hơn database (SEC-02). | Review; `GitHubSignInFlowTests` khẳng định log đăng nhập không chứa secret hay dữ liệu hồ sơ; luật analyzer cho logging khi được chọn. |
| OBS-03 | Mọi dịch vụ đều mở endpoint liveness công khai gọn nhẹ (`/v1/health`, `/v1/alive`) không gọi I/O phụ thuộc, và chỉ đặt kiểm tra readiness phụ thuộc (`/v1/health/ready`, có cache ngắn, chỉ trả chuỗi trạng thái) trên listener quản trị hoặc health nội bộ. | Bộ điều phối và AppHost cần tín hiệu sẵn sàng mà không để lưu lượng công khai chưa xác thực nhân rộng yêu cầu vào PostgreSQL, Valkey hay RabbitMQ hoặc lộ chi tiết lỗi nội bộ. | `ApiHealthTests` trong `AriadnevFeed.Api.IntegrationTests` và `HealthTests` trong `AriadnevFeed.Ingestion.IntegrationTests`. |
| OBS-04 | Đặt tên span theo quy ước ngữ nghĩa của OpenTelemetry. | Dashboard và truy vấn dựa vào các tên chuẩn. | Review; `InboxDeliveryTests` và `FeedReadModelIntegrationTests` xác minh truyền trace W3C xuyên qua `poll feed source`, `send platform.events` và `process platform.events`. |

## Activity source và meter

`AriadnevFeed.ServiceDefaults` đăng ký `AriadnevFeed.*` cho cả trace và metric cùng instrumentation ASP.NET Core, HTTP client, runtime và Npgsql (không nhận span trùng lặp của `RabbitMQ.Client.*`):

- **`AriadnevFeed.Platform.Messaging`** (ActivitySource + Meter): các span `send platform.events` và `process platform.events`; các metric `ariadnevfeed.outbox.oldest_unpublished_age`, `ariadnevfeed.outbox.parked`, `ariadnevfeed.outbox.publish_failures`, `ariadnevfeed.inbox.retries` và `ariadnevfeed.inbox.dead_lettered`.
- **`AriadnevFeed.Ingestion`** (ActivitySource + Meter): span `poll feed source`; các metric `ariadnevfeed.ingestion.fetches` (nhãn `outcome`: `updated`, `not_modified`, `failed`), `ariadnevfeed.ingestion.entries_discovered` và `ariadnevfeed.ingestion.entries_skipped`.
- **`AriadnevFeed.Feed`** (Meter): các metric `ariadnevfeed.feed.items_created`, `ariadnevfeed.feed.items_revised` và `ariadnevfeed.feed.revisions_ignored`.
- **`AriadnevFeed.Repositories`** (ActivitySource + Meter): các metric của client GitHub `ariadnevfeed.repositories.github.requests` (nhãn `api`: `graphql`, `search`, và nhãn `outcome`: `ok`, `rate_limited`, `failed`), `ariadnevfeed.repositories.github.points_remaining` và `ariadnevfeed.repositories.github.token_expires_in_days` (chỉ khi GitHub gửi header hạn của token). Mỗi yêu cầu đơn lẻ dùng span HTTP client chuẩn, không thêm span riêng (OBS-04). Các job thu thập thêm các span nội bộ `discover repositories`, `import gh archive`, `collect star snapshots` và `maintain repositories` (nhãn `ariadnevfeed.job.run_key` và `ariadnevfeed.job.outcome`), cùng các metric `ariadnevfeed.repositories.candidates` (nhãn `source`: `search`, `archive`, nhãn `outcome`: `admitted`, `resumed`, `displaced`, `skipped`, và `reason` khi bị bỏ qua), `ariadnevfeed.repositories.tracked` (gauge theo `state`), `ariadnevfeed.repositories.snapshots_written`, `ariadnevfeed.repositories.sweep_coverage` (gauge, từ 0 đến 1), `ariadnevfeed.repositories.sweep_duration` (giây) và `ariadnevfeed.repositories.partition_failures`. Job xếp hạng thêm span nội bộ `compute rankings` với cùng hai nhãn đó, và các metric `ariadnevfeed.repositories.rankings_published` và `ariadnevfeed.repositories.ranking_eligible` (counter và gauge, nhãn `period`: `day`, `week`, `month`), `ariadnevfeed.repositories.last_publication_age` (gauge, số giây từ lần công bố gần nhất) và `ariadnevfeed.repositories.rankings_late` (số ngày công bố khi độ phủ chưa đạt 99%). Luồng sự kiện xếp hạng của host API thêm `ariadnevfeed.repositories.live.connections` (up-down counter, số luồng đang mở), `ariadnevfeed.repositories.live.connections_rejected` (số luồng bị từ chối khi chạm giới hạn kết nối), `ariadnevfeed.repositories.live.events_sent` (số sự kiện đã ghi, tính cả phát lại) và `ariadnevfeed.repositories.live.watch_failures` (số lần thăm dò publication mới bị lỗi). Mỗi luồng có span request chuẩn `GET /v1/rankings/events` và không có span riêng cho từng sự kiện.
- **`Identity`** dùng telemetry chuẩn của ASP.NET Core, HTTP client và Npgsql cùng các nhóm `ILogger` có cấu trúc dưới `AriadnevFeed.Api.Identity.*` (chưa có activity source hay meter riêng).

OBS-02 và OBS-04 vẫn chủ yếu cưỡng chế bằng review: liệu một dòng log tuỳ ý có chứa dữ liệu cá nhân hay mọi tên span mới có theo quy ước ngữ nghĩa hay không phụ thuộc vào ý nghĩa mà không analyzer nào trong stack hiện tại kiểm được.
