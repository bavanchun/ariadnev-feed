---
source: docs/adr/0008-use-postgresql-ef-core-and-dapper.md
source_sha256: 291fcd5d5e44e7dfb2479119289d04bf59f06096b7143a6ad08cf31e5d5080cb
---

# 0008 Dùng PostgreSQL managed, EF Core và Dapper

## Trạng thái

Đã chấp thuận ngày 2026-11-22.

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
