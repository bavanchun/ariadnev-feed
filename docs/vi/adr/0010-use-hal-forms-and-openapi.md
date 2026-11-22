---
source: docs/adr/0010-use-hal-forms-and-openapi.md
source_sha256: 25bd64844e1f9437d4b3808557835eea98c2d001548d240f2a467af3606c8e48
---

# 0010 Dùng HAL-FORMS và OpenAPI cho REST công khai

## Trạng thái

Đã chấp thuận ngày 2026-11-22.

## Bối cảnh

API công khai cần cho client và agent khám phá được các hành động từ phản hồi. Frontend cũng cần hợp đồng máy đọc được để sinh client.

## Quyết định

Triển khai REST Richardson Level 3 bằng lớp HAL-FORMS gọn tự viết, với phiên bản trên đường dẫn bắt đầu bằng `/v1`. Dùng `_links`, `_embedded` và `_templates` để biểu diễn tài nguyên và hành động. Sinh OpenAPI 3.1 lúc build và commit tệp đã sinh. Nghiên cứu backend ngày 2026-11-22 xác minh target .NET đã chọn hỗ trợ OpenAPI 3.1.

## Hệ quả

OpenAPI mô tả cấu trúc bao và media type. Link và biểu mẫu được xác định theo trạng thái lúc chạy, nên cần kiểm trong các bài kiểm thử API. Frontend nhận hợp đồng đã sinh theo [luồng thay đổi API](../architecture/overview.md#thay-đổi-hợp-đồng-api).

## Phương án đã loại

- Dùng thư viện HAL-FORMS có sẵn. Các lựa chọn được rà soát còn non, chưa bao phủ đủ hoặc thiếu giấy phép công bố.
- Dùng OpenAPI 3.2 ngay ở nền móng. Rà soát ngày 2026-11-22 cho thấy cần target .NET mới hơn, trong khi hỗ trợ của trình sinh client frontend chưa được xác minh.

## Nguồn

- [Hợp đồng brainstorm nền móng](../../../plans/reports/brainstorm-261122-1931-ariadnevfeed-foundation.md)
- [Nghiên cứu bộ công cụ backend](../../../plans/reports/researcher-261122-2159-dotnet-backend-stack.md)
- [Nghiên cứu frontend và quản trị](../../../plans/reports/researcher-261122-2159-frontend-infra-governance.md)
- [Phase bộ luật workspace](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-01-workspace-rulebook.md)
- [Phase khung backend](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-03-backend-scaffold.md)
