---
source: docs/adr/0026-ingest-feeds-through-module-schemas-and-the-outbox.md
source_sha256: 0d63d961680622c71eee197867adf3431c56b02a0cc3441cb9e7a4d90242a524
---

# 0026 Thu thập feed qua các schema theo module và outbox

## Trạng thái

Đã chấp thuận ngày 2026-11-23 (trưởng dự án duyệt theo quyền uỷ thác của chủ dự án).

## Bối cảnh

Giai đoạn 0 đã thiết lập các tầng Clean Architecture dùng chung (ADR 0006), bộ điều phối tự xây, transactional outbox và consumer inbox (ADR 0007), PostgreSQL với EF Core (ADR 0008), RabbitMQ và Grafana OTEL LGTM (ADR 0009, ADR 0012), cùng chính sách điều kiện nguồn tin (ADR 0019).

Giai đoạn 1A đưa vào lát cắt dọc sản phẩm đầu tiên: thu thập định kỳ các nguồn RSS/Atom đã duyệt, phát các mục mới phát hiện một cách tin cậy qua PostgreSQL và RabbitMQ, chiếu chúng sang mô hình đọc và phục vụ qua API HAL-FORMS. Để giữ ranh giới module có thể cưỡng chế khi dùng chung một database PostgreSQL (DATA-01), thay đổi trạng thái và ghi outbox/inbox phải commit nguyên tử xuyên qua nhiều `DbContext` của module, việc tải HTTP ra ngoài phải phòng chống SSRF và phản hồi quá khổ (SEC-03), lớp nhắn tin phải chịu được tin độc hại và lỗi broker đồng thời giữ liền mạch trace phân tán (DATA-05, OBS-04), và mọi nguồn feed phải có bản ghi cho phép trước khi bắt đầu quét (ADR 0019).

## Quyết định

### 1. Schema PostgreSQL theo từng module và đơn vị công việc dùng chung

- Giữ một database PostgreSQL (`platform`) với bốn schema thuộc quyền sở hữu của từng module: `platform` (`PlatformDbContext`), `ingestion` (`IngestionDbContext`), `feed` (`FeedDbContext`) và `identity` (`IdentityDbContext`). Mỗi context cài đặt `IModuleDbContext`, chỉ ánh xạ bảng trong schema riêng của nó, giữ bảng lịch sử migration riêng (`<schema>.__ef_migrations`) và dùng khoá chính UUID v7 sinh ở ứng dụng (`ValueGeneratedNever()`).
- Dùng chung một kết nối `NpgsqlConnection` theo phạm vi (`ModuleConnection`) cho mọi `IModuleDbContext` đã đăng ký (`AddModuleDbContext<TContext>()`). `UnitOfWork` mở một `NpgsqlTransaction`, đưa mọi context đã resolve vào chung transaction bằng `Database.UseTransactionAsync`, lưu các context có thay đổi rồi commit hoặc rollback nguyên tử.
- `DatabaseMigrator` tự động tìm mọi `IModuleDbContext` trong `AriadnevFeed.Infrastructure` bằng reflection và chạy migration cho `platform` trước, sau đó đến các schema còn lại theo thứ tự chữ cái. `tools/check-migrations.sh` kiểm tra mọi context được phát hiện trong CI.
- `SchemaOwnershipTests` và `FeedModuleTests` cưỡng chế tính tách biệt schema, giới hạn bảng outbox/inbox chỉ thuộc `PlatformDbContext`, và bảo đảm module `Feed` chỉ phụ thuộc vào `Ingestion` thông qua sự kiện tích hợp `FeedEntryDiscovered`.

### 2. Mô hình đọc Feed hướng sự kiện

- `Feed` sở hữu `feed.sources` và `feed.items` với chỉ mục duy nhất trên `(source_id, external_id)` và chỉ mục keyset giảm dần trên `(listed_at DESC, id DESC)` (`IX_items_listed_at_id`). Kết quả `EXPLAIN` trên PostgreSQL 18 với 600 dòng dữ liệu mẫu xác nhận truy vấn dùng `Index Scan using "IX_items_listed_at_id"` cho phân trang keyset.
- `FeedEntryDiscoveredProcessor` tiêu thụ `ingestion.feed-entry-discovered.v1` bên trong transaction inbox, ghi trực tiếp qua `FeedDbContext`/`IFeedStore`. Mục mới nhận mã UUID v7 và `listed_at` bất biến; bản sửa đổi nội dung chỉ cập nhật khi mới hơn (`observed_at`), còn bản cũ hơn hoặc không đổi bị bỏ qua.

### 3. Thiết kế quét-và-ghi nhận cho Ingestion

- `SourcePollingService` giành quyền xử lý các nguồn đến hạn một cách nguyên tử bằng `FOR UPDATE SKIP LOCKED` (`FeedSourceStore`) với thời hạn giữ lượt theo lô bằng `FetchTimeout * BatchSize` để nhiều tiến trình quét đồng thời không bao giờ quét trùng một nguồn và các mục sau trong cùng lô không hết hạn trong khi các mục trước vẫn đang quét.
- Việc tải HTTP chạy hoàn toàn bên ngoài transaction database. `HttpFeedFetcher` gửi `User-Agent: AriadnevFeed/<version> (+https://feed.ariadnev.com)` cùng header GET có điều kiện (`If-None-Match`, `If-Modified-Since`) từ giá trị kiểm chứng đã lưu.
- Giới hạn tải ra ngoài: timeout kết nối 5 giây, tổng timeout tải 20 giây, tối đa 3 lần chuyển hướng `http`/`https` (`AllowAutoRedirect = false` và kiểm tra thủ công từng bước), giới hạn 2 MiB dữ liệu sau giải nén, cấm xử lý XML DTD (`DtdProcessing.Prohibit`, `XmlResolver = null`), bóc tách văn bản thuần từ HTML bằng AngleSharp cho đoạn trích, và áp dụng chung `FeedEntryLimits` giữa Ingestion và Feed (bỏ qua và đếm các mục có `OriginalUrl` đã phân giải vượt quá 2048 ký tự; băm các `ExternalId` vượt quá 1024 ký tự sang `sha256:<64-ký-tự-hex-chữ-thường>`).
- `RecordFetchedEntriesHandler` ghi `ingestion.seen_entries`, cập nhật bộ kiểm chứng/lịch quét nguồn và xếp hàng `ingestion.feed-entry-discovered.v1` vào `platform.outbox_messages` trong cùng một transaction `UnitOfWork`. Các mục không hợp lệ bị bỏ qua và đếm (`ariadnevfeed.ingestion.entries_skipped`).
- Các lần tải lỗi—bao gồm ngắt kết nối giữa thân phản hồi HTTP và lỗi giải nén (`IOException` và `InvalidDataException`, phân loại là `FetchFailureKind.Transport`)—áp dụng backoff theo hàm mũ `min(pollInterval * 2^consecutiveFailures, 6 giờ)` (`RecordFetchFailureHandler`). Các ngoại lệ ngoài dự kiến khi quét trong `SourcePollingService.PollSourceAsync` cũng gửi `RecordFetchFailure` (`FetchFailureKind.Transport`) trong khối bảo vệ để sự cố database khi ghi nhận backoff không thể làm sập vòng lặp quét.

### 4. Bộ chặn địa chỉ SSRF (`AddressGuard`)

- `SocketsHttpHandler` của `HttpFeedFetcher` đặt `UseProxy = false` để các lượt tải feed ra ngoài kết nối trực tiếp và bỏ qua biến môi trường proxy (`HTTP_PROXY`, `HTTPS_PROXY`, `ALL_PROXY`) thay vì đi vòng qua `AddressGuard`. Nếu sau này cần điều hướng lưu lượng feed qua egress proxy thì phải có ADR riêng vì quy tắc kiểm tra địa chỉ sẽ chuyển sang proxy.
- `AddressGuard` gắn vào `SocketsHttpHandler.ConnectCallback` và phân giải địa chỉ đích trên yêu cầu ban đầu lẫn mọi bước chuyển hướng. Khi `Ingestion:AllowPrivateAddresses` là `false` (mặc định), nó kiểm tra mọi địa chỉ IPv4/IPv6 đã phân giải đều là công khai (từ chối loopback, RFC 1918 nội bộ, CGNAT, link-local, unique-local, multicast, dải tài liệu/dành riêng, dải relay 6to4 đã lỗi thời `192.88.99.0/24`, và địa chỉ IPv4-mapped/6to4/NAT64 không công khai) trước khi thử kết nối socket.
- Sau khi xác nhận mọi địa chỉ phân giải đều công khai, `AddressGuard` kết nối theo RFC 8305 Happy Eyeballs (xen kẽ họ địa chỉ với độ trễ lệch 250 ms) để các feed dual-stack vẫn thành công trên máy có tuyến IPv6 không tới được mà không làm yếu bộ chặn SSRF.
- `IngestionOptionsValidator` chặn khởi động nếu `Ingestion:AllowPrivateAddresses` được đặt `true` ngoài môi trường `Development`.

### 5. Đỗ outbox, thử lại inbox, dead-letter và truyền ngữ cảnh trace

- **Thử lại và đỗ outbox**: `OutboxPublisher` lấy các dòng chờ chưa đỗ (`WHERE published_at IS NULL AND parked_at IS NULL` và `next_attempt_at IS NULL OR next_attempt_at <= now`) bằng `FOR UPDATE SKIP LOCKED` và phát lên RabbitMQ có publisher confirms (`mandatory: true`). Khi lỗi, hệ thống tăng `attempts`, ghi loại ngoại lệ và thông điệp (cắt tối đa 500 ký tự; không bao giờ ghi payload) vào `last_error`, và lên lịch backoff theo hàm mũ `min(2^attempts giây, 5 phút)`. Sau `10` lần thất bại, `parked_at` được gán (đánh chỉ mục bởi `IX_outbox_messages_parked_at`) để các dòng sau tiếp tục được phát.
- **Thử lại inbox và dead-letter**: `InboxConsumer` khai báo `platform.events.retry` (`x-message-ttl` 30000 ms, dead-letter quay lại `platform.events`) mà không thay đổi tham số của hàng đợi `platform.events` hiện có. Tin độc hại (phong bì không nhận diện, tên sự kiện không biết, `JsonException` hoặc `InvalidDataException`) bị nack (`requeue: false`) thẳng sang `platform.events.dead` ngay lần giao đầu tiên. Lỗi tạm thời được phát lại có confirms sang `platform.events.retry` với `x-delivery-attempt` tăng từ `1` (xoá các header `x-death` của broker) trước khi ack bản gốc; tới lần giao thứ `5`, tin bị đẩy sang `platform.events.dead`. Khi lịch sử `x-death` cho thấy tin từng bị dead-letter hoặc phát lại từ `platform.events.dead`, bộ đếm số lần thử được đặt lại để tin phát lại có đủ ngân sách thử lại. `BasicAckAsync` nằm ngoài khối `try/catch` của handler để lỗi ack không kích hoạt phát lại trùng lặp.
- **Truyền ngữ cảnh trace W3C**: `Outbox.Enqueue` lưu `Activity.Current` vào `trace_parent` và `trace_state` trên `platform.outbox_messages`. Kiểm tra `RabbitMQ.Client` 7.2.2 cho thấy các nguồn dựng sẵn `RabbitMQ.Client.Publisher` / `Subscriber` không khôi phục được `ActivityContext` lưu từ outbox và phát span `publish`/`deliver` với `messaging.destination.name = "amq.default"`. Vì vậy, `ServiceDefaultsExtensions` chỉ đăng ký `AriadnevFeed.*` (không lấy `RabbitMQ.Client.*`), còn `AriadnevFeed.Platform.Messaging` phát span `send platform.events` (Producer) và `process platform.events` (Consumer) kèm truyền header W3C `traceparent`/`tracestate`, nối liền `poll feed source` -> `send platform.events` -> `process platform.events` -> ghi Npgsql `feed.items` trong một trace phân tán duy nhất.

### 6. Yêu cầu phê duyệt nguồn bắt buộc và nguồn duyệt đầu tiên

- Mọi nguồn cấu hình trong `Ingestion:Sources` phải khai báo `approvedOn` (`YYYY-MM-DD`), `licence` (mã SPDX hoặc `terms`) và `termsUrl`. `IngestionOptionsValidator` từ chối khởi động nếu thiếu bất kỳ trường phê duyệt nào.
- **web.dev Blog** (`key: web-dev-blog`, feed `https://web.dev/static/blog/feed.xml`, trang `https://web.dev/blog/`, ngôn ngữ `en`, chu kỳ 60 phút, đoạn trích tối đa 500 ký tự, `CC-BY-4.0`, điều khoản `https://developers.google.com/site-policies`) được trưởng dự án duyệt theo quyền uỷ thác của chủ dự án ngày 2026-11-23 làm nguồn đầu tiên vì cung cấp feed RSS 2.0 rõ ràng, phù hợp lập trình viên, có tóm tắt văn bản thuần do nhà xuất bản viết và cấp phép Creative Commons Attribution 4.0 cho phép lưu trữ và hiển thị tiêu đề, liên kết, ngày và đoạn trích kèm ghi nguồn (tên nguồn và liên kết bài gốc).

## Hệ quả

- Thêm module mới đòi hỏi cài đặt `IModuleDbContext`, đăng ký bằng `AddModuleDbContext<TContext>()` và tạo migration trong schema riêng; `DatabaseMigrator`, `tools/check-migrations.sh` và `SchemaOwnershipTests` tự động nhận biết.
- Đổi `Messaging:InboxRetryDelay` sau khi `platform.events.retry` đã tồn tại đòi hỏi xả cạn và xoá hàng đợi retry trước khi khởi động lại host vì RabbitMQ xem `x-message-ttl` là bất biến.
- Hướng dẫn phát lại dòng outbox bị đỗ (đặt lại `parked_at`/`attempts` bằng SQL) và tin dead-letter (shovel trên giao diện quản trị RabbitMQ) được ghi trong `README.md` của backend.
- Quét feed ra ngoài được bảo vệ mặc định chống SSRF và cạn bộ nhớ, trong khi test tích hợp local chỉ có thể bật địa chỉ loopback trong môi trường `Development`/test.

## Phương án bị từ chối

- **Một `DbContext` chung cho mọi module**: Ghép chặt mô hình thực thể, migration và theo dõi thay đổi giữa các miền không liên quan và làm yếu việc cưỡng chế quyền sở hữu schema (DATA-01).
- **Module Feed đọc thẳng schema `ingestion`**: Phá vỡ cô lập module, gắn hiệu năng truy vấn API và tiến hoá schema vào nội bộ của ingestion, và cản trở đánh chỉ mục riêng cho mô hình đọc.
- **Tải HTTP feed bên trong transaction database**: Giữ kết nối PostgreSQL và khoá dòng suốt thời gian trễ mạng và timeout, dễ làm cạn bể kết nối và nghẽn khoá.
- **Sửa trực tiếp tham số hàng đợi `platform.events`**: RabbitMQ từ chối khai báo lại hàng đợi đã có với tham số khác (`PRECONDITION_FAILED`); tách hàng đợi riêng `platform.events.retry` tránh phải xoá thay thế hàng đợi chính.

## Nguồn

- [ADR 0006 Dùng chung các tầng Clean Architecture](0006-share-clean-architecture-layers.md)
- [ADR 0007 Tự xây dispatcher, outbox và consumer](0007-build-dispatcher-outbox-and-consumer.md)
- [ADR 0008 Dùng PostgreSQL, EF Core và Dapper](0008-use-postgresql-ef-core-and-dapper.md)
- [ADR 0009 Dùng Valkey và RabbitMQ](0009-use-valkey-and-rabbitmq.md)
- [ADR 0012 Dùng OpenTelemetry và bộ Grafana](0012-use-opentelemetry-and-grafana.md)
- [ADR 0019 Xác định phạm vi sản phẩm và điều kiện nguồn tin](0019-define-product-scope-and-sources.md)
- [Luật dữ liệu và nhắn tin](../rules/data-and-messaging.md)
- [Luật bảo mật](../rules/security.md)
- [Luật quan sát hệ thống](../rules/observability.md)
- [Kế hoạch lát cắt backend đầu tiên](https://github.com/bavanchun/ariadnev-feed/blob/60b2eb2/plans/261123-1302-backend-first-slice-and-github-sign-in/plan.md)
