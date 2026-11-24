---
source: docs/adr/0013-use-aspire-for-local-development.md
source_sha256: 58121c38aeaa0d223150319b59a8eb238999b74858d9ac1fa803ac5304a88600
---

# 0013 Dùng Aspire để phát triển local

## Trạng thái

Đã chấp thuận ngày 2026-11-22.
Đã sửa đổi ngày 2026-11-24: runtime container production là Docker Compose trên máy của chủ dự án ([ADR 0032](0032-host-the-backend-on-the-owners-machine.md)).

## Bối cảnh

Người đóng góp cần dựng lại được môi trường gồm API, Ingestion, PostgreSQL, Valkey, RabbitMQ và bộ Grafana local.

## Quyết định

Dùng Aspire ở local. Nghiên cứu backend ngày 2026-11-22 đã kiểm chứng Aspire 17.0.0 với AppHost dạng `Microsoft.NET.Sdk` và cách đăng ký project theo đường dẫn qua `AddDotnetProject`. Chạy AppHost ở local bằng Aspire CLI. Triển khai container chuẩn ở production và giữ AppHost ngoài đường chạy production.

## Hệ quả

Ngày 2026-11-22, nhóm dựng khung backend đã kiểm chứng AppHost build được trong container sạch `mcr.microsoft.com/dotnet/sdk:10.0.404`. Lệnh `command -v aspire` không tìm thấy CLI. Lệnh build chạy thành công với 0 cảnh báo và 0 lỗi. CI chỉ cần .NET SDK để build AppHost.

Worker backend đã đọc và tính checksum của script cài Aspire CLI 17.0.0 cho môi trường local trước khi chạy. SHA-256 của script là `df1247d87f6e5ca83e71abf55f78bca1bd9a421a3f2f0fd5481f153fc958632a`.

## Phương án đã loại

- Bắt đầu với dạng `Aspire.AppHost.Sdk` và `AddProject<T>` đã bị đánh dấu lỗi thời. Sẽ phát sinh việc chuyển đổi ngay từ đầu.
- Dùng Aspire làm runtime production. Việc triển khai production cần chuyển được giữa các nơi chạy container.

## Nguồn

- [Nghiên cứu bộ công cụ backend](../../../plans/reports/researcher-261122-2159-dotnet-backend-stack.md)
- [Phase khung backend](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-03-backend-scaffold.md)
- [PR khung backend và kết quả kiểm chứng](https://github.com/bavanchun/ariadnev-feed-backend/pull/1)
- [Kế hoạch nền móng](../../../plans/261122-1512-foundation-scaffold-and-governance/plan.md)
