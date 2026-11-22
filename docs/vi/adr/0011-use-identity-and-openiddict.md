---
source: docs/adr/0011-use-identity-and-openiddict.md
source_sha256: 53ba7d96cd3a761efdc3fa834bb7218f431bf73c7b7df0e1f115ec5469567920
---

# 0011 Dùng ASP.NET Core Identity và OpenIddict

## Trạng thái

Đã chấp thuận ngày 2026-11-22.

## Bối cảnh

Ứng dụng web, client API bên thứ ba và MCP từ xa cần một ranh giới chung cho danh tính và uỷ quyền. Sản phẩm public dự kiến hỗ trợ đăng nhập bằng GitHub, Google và email.

## Quyết định

Dùng ASP.NET Core Identity để quản lý người dùng và đăng nhập, OpenIddict làm máy chủ OAuth và OpenID Connect. Bắt đầu với đăng nhập GitHub ở Giai đoạn 1A. Nghiên cứu backend ngày 2026-11-22 xác nhận OpenIddict 7.9.0 hỗ trợ PKCE và discovery, nhưng chưa hỗ trợ Dynamic Client Registration (DCR) và Client ID Metadata Documents (CIMD).

## Hệ quả

Client MCP từ xa cần endpoint đăng ký do dự án cung cấp hoặc client được đăng ký trước. Khi lập kế hoạch MCP, xác định các client bắt buộc phải kết nối được. Nghiên cứu ưu tiên CIMD khi có hỗ trợ và ghi nhận DCR đã bị đánh dấu lỗi thời trong bản đặc tả MCP được rà soát.

## Phương án đã loại

- Keycloak hoặc một dịch vụ danh tính riêng. Dự án sẽ phải vận hành thêm một dịch vụ cho chức năng mà API .NET có thể đảm nhiệm.
- Giả định OpenIddict có sẵn cơ chế đăng ký cho mọi client MCP. Các thiếu hụt đã kiểm chứng khiến đăng ký trở thành quyết định thiết kế riêng.

## Nguồn

- [Hợp đồng brainstorm nền móng](../../../plans/reports/brainstorm-261122-1931-ariadnevfeed-foundation.md)
- [Nghiên cứu bộ công cụ backend](../../../plans/reports/researcher-261122-2159-dotnet-backend-stack.md)
- [Phase hồ sơ quyết định](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-02-decision-records-and-roadmap.md)
