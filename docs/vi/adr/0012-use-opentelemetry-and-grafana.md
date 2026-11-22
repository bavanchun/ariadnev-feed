---
source: docs/adr/0012-use-opentelemetry-and-grafana.md
source_sha256: 0741801ef734c86649fc0885ff29dfe5f69335ed979529994c31158e0189aef4
---

# 0012 Dùng OpenTelemetry và bộ Grafana

## Trạng thái

Đã chấp thuận ngày 2026-11-22.

## Bối cảnh

API và worker cần liên kết telemetry cho HTTP, gRPC, thông điệp và truy cập dữ liệu. Nền móng cũng cần môi trường local gọn.

## Quyết định

Xuất trace, metric và log qua OTLP bằng OpenTelemetry và `ILogger`. Chạy một container `grafana/otel-lgtm` ở local cho Grafana, Loki, Tempo và Prometheus. Nghiên cứu backend ngày 2026-11-22 đã kiểm chứng các thành phần OpenTelemetry lõi bản 1.21.0 và `grafana/otel-lgtm` bản 0.41.1.

## Hệ quả

Cùng một giao thức telemetry có thể dùng với các collector khác nhau giữa local và production. Tại ngày 2026-11-22, các gói instrumentation riêng cho EF Core, client gRPC và `StackExchange.Redis` vẫn ở dạng prerelease. Có thể kết hợp instrumentation HTTP và runtime ổn định với tín hiệu có sẵn như trace Npgsql để mở rộng độ bao phủ mà không phụ thuộc mọi gói prerelease.

## Phương án đã loại

- Chạy riêng một container local cho từng thành phần telemetry. Một container chung giảm công thiết lập.
- Thêm lớp trừu tượng ghi log ở giai đoạn nền móng. `ILogger` và OTLP đã hỗ trợ luồng cần thiết.

## Nguồn

- [Hợp đồng brainstorm nền móng](../../../plans/reports/brainstorm-261122-1931-ariadnevfeed-foundation.md)
- [Nghiên cứu bộ công cụ backend](../../../plans/reports/researcher-261122-2159-dotnet-backend-stack.md)
- [Phase khung backend](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-03-backend-scaffold.md)
