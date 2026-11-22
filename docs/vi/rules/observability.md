---
source: docs/rules/observability.md
source_sha256: d5fb07ce8fc9367a1975f03c5e04ffac475746a4dbdf8e1b491833b0bdf73b67
---
# Luật quan sát hệ thống

Nhóm OBS. Áp dụng cho repo `backend`.

| Mã | Luật | Lý do | Cưỡng chế bằng |
|---|---|---|---|
| OBS-01 | Xuất trace, metric và log qua OTLP. | Một giao thức nuôi cả bộ Grafana và cho phép đổi backend về sau. | Project `ServiceDefaults`; chạy AppHost. |
| OBS-02 | Ghi log qua `ILogger`. Không bao giờ ghi dữ liệu cá nhân hay secret vào dòng log. | Log đi tới những nơi kiểm soát truy cập yếu hơn database (SEC-02). | Review; luật analyzer cho logging khi được chọn. |
| OBS-03 | Mọi dịch vụ đều mở một health check. | Bộ điều phối và AppHost cần một tín hiệu để chờ và để khởi động lại. | Test tích hợp khẳng định endpoint health. |
| OBS-04 | Đặt tên span theo quy ước ngữ nghĩa của OpenTelemetry. | Dashboard và truy vấn dựa vào các tên chuẩn. | Review. |

OBS-02 và OBS-04 chỉ có review: một dòng log có chứa dữ liệu cá nhân hay không, hoặc một tên span có theo quy ước hay không, phụ thuộc vào ý nghĩa mà không analyzer nào trong stack hiện tại kiểm được.
