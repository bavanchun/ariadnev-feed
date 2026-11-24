---
source: docs/adr/0008-use-postgresql-ef-core-and-dapper.md
source_sha256: 5831a64d7253db9a35063652a4e86be14a5f663705ee9286f448e02e68b6342d
---

# 0008 Dùng PostgreSQL managed, EF Core và Dapper

## Trạng thái

Đã chấp thuận ngày 2026-11-22.
Đã sửa đổi ngày 2026-11-24: production chạy PostgreSQL 18 tự host trên máy của chủ dự án ([ADR 0032](0032-host-the-backend-on-the-owners-machine.md)); PostgreSQL managed vẫn là lựa chọn khi chuyển lên VPS.

## Bối cảnh

Backend cần lưu dữ liệu thu thập theo giao dịch và đọc nhanh để xếp hạng. Lịch sử sao sẽ tăng thành một bảng chuỗi thời gian lớn.

## Quyết định

Dùng PostgreSQL managed ở production với khoá UUID v7 sinh ở ứng dụng. Dùng EF Core để ghi và chạy migration, Dapper cho truy vấn xếp hạng nặng và SQL trong migration để phân vùng bảng.

## Hệ quả

Chọn nhà cung cấp và khu vực khi lập kế hoạch triển khai. Khoá do ứng dụng sinh không phụ thuộc giá trị mặc định phía máy chủ. Đường ghi dùng hàm `uuidv7()` có sẵn yêu cầu PostgreSQL 18 trở lên, theo kiểm chứng ngày 2026-11-22. Cần xác định cách phân vùng trong schema và migration.

## Phương án đã loại

- Dùng giá trị UUID mặc định của database ở mọi nơi. Mọi đường ghi sẽ phụ thuộc hỗ trợ phía máy chủ.
- Chỉ dùng EF Core hoặc chỉ dùng Dapper. Cách đầu mất quyền kiểm soát SQL cho truy vấn xếp hạng nặng, cách sau bỏ quy trình migration và quản lý đơn vị công việc của EF Core.

## Nguồn

- [Hợp đồng brainstorm nền móng](../../../plans/reports/brainstorm-261122-1931-ariadnevfeed-foundation.md)
- [Nghiên cứu bộ công cụ backend](../../../plans/reports/researcher-261122-2159-dotnet-backend-stack.md)
- [Phase khung backend](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-03-backend-scaffold.md)
- [Dung lượng và chi phí snapshot](../roadmap/cost-and-limits.md)
