---
source: docs/adr/0013-use-aspire-for-local-development.md
source_sha256: 2fbc3e343e8152cef11119722baf4bc887e8c703001a4d1ee860ba0dfc35c332
---

# 0013 Dùng Aspire để phát triển local

## Trạng thái

Đã chấp thuận ngày 2026-11-22.

## Bối cảnh

Người đóng góp cần dựng lại được môi trường gồm API, Ingestion, PostgreSQL, Valkey, RabbitMQ và bộ Grafana local.

## Quyết định

Dùng Aspire ở local. Nghiên cứu backend ngày 2026-11-22 đã kiểm chứng Aspire 17.0.0 với AppHost dạng `Microsoft.NET.Sdk`, đăng ký project theo đường dẫn qua `AddDotnetProject`, cùng yêu cầu Aspire CLI cho AppHost C#. Triển khai container chuẩn ở production và giữ AppHost ngoài đường chạy production.

## Hệ quả

Môi trường local có Aspire CLI. Việc CI có cần CLI hay không vẫn chưa được xác nhận. Build AppHost trong container sạch không có CLI. Nếu build lỗi hoặc báo cảnh báo, cài CLI đã ghim vào job build và dùng checksum của trình cài đặt đã ghi. Ghi lệnh build trong môi trường sạch, thông tin môi trường, kết quả thoát và cảnh báo nếu có, cùng phiên bản và cấu hình CI khi cần CLI.

## Phương án đã loại

- Bắt đầu với dạng `Aspire.AppHost.Sdk` và `AddProject<T>` đã bị đánh dấu lỗi thời. Sẽ phát sinh việc chuyển đổi ngay từ đầu.
- Dùng Aspire làm runtime production. Việc triển khai production cần chuyển được giữa các nơi chạy container.

## Nguồn

- [Nghiên cứu bộ công cụ backend](../../../plans/reports/researcher-261122-2159-dotnet-backend-stack.md)
- [Phase khung backend](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-03-backend-scaffold.md)
- [Kế hoạch nền móng](../../../plans/261122-1512-foundation-scaffold-and-governance/plan.md)
