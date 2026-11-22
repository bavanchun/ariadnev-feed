---
source: docs/adr/0014-use-tanstack-start-workers-bff.md
source_sha256: 576efc34b713739e6e99654f68efd7f8df692c78a8b51c6ee74e9c7bb4c8e770
---

# 0014 Dùng TanStack Start trên Workers theo mô hình BFF

## Trạng thái

Đã chấp thuận ngày 2026-11-22.

## Bối cảnh

Ứng dụng web cần render phía máy chủ trên Cloudflare Workers và quản lý phiên xác thực khi gọi API .NET. Phiên trình duyệt phải giữ token OAuth ở phía máy chủ.

## Quyết định

Dùng TanStack Start trên Workers làm backend for frontend (BFF). Giữ lệnh gọi backend, access token và refresh token trong mã phía máy chủ. Trình duyệt nhận một cookie phiên có tiền tố `__Host-`, cùng `HttpOnly`, `Secure`, `SameSite=Lax` và `Path=/`. Chống CSRF cho request làm đổi trạng thái xác thực bằng cookie.

## Hệ quả

Trình duyệt và API phối hợp qua BFF. Edge cache có thể phục vụ nội dung public, còn phản hồi xác thực cần cách ly. Chọn nơi lưu phiên khi làm BFF. Giai đoạn nền móng kiểm SSR và sinh client, còn BFF thuộc Giai đoạn 3.

## Phương án đã loại

- Để mã trình duyệt gọi API bằng token OAuth. Việc này mở rộng nơi token có thể lộ và đưa quản lý phiên xuống trình duyệt.
- Dựng frontend dưới dạng SPA chỉ chạy ở client. Cách này bỏ mô hình SSR và render tại edge đã được chọn.

## Nguồn

- [Hợp đồng brainstorm nền móng](../../../plans/reports/brainstorm-261122-1931-ariadnevfeed-foundation.md)
- [Nghiên cứu frontend và quản trị](../../../plans/reports/researcher-261122-2159-frontend-infra-governance.md)
- [Phase khung frontend](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-04-frontend-scaffold.md)
- [Lộ trình triển khai](../roadmap/roadmap.md)
