---
source: docs/adr/0023-store-bff-sessions-in-durable-objects.md
source_sha256: dbff0292ce8b59e889cdf943fe5fab05b0798eae65b9280f19e210d4e0d7b1e1
---

# 0023 Lưu phiên BFF trong Durable Objects

## Trạng thái

Đã chấp thuận ngày 2026-11-23, do trưởng dự án duyệt theo quyền chủ dự án đã ủy quyền.

## Bối cảnh

ADR 0014 đặt ứng dụng web làm backend for frontend (BFF) trên Workers và để việc chọn nơi lưu phiên lại cho lúc dựng BFF. API cấp access token và ID token có hiệu lực 15 phút, cùng refresh token có hiệu lực 14 ngày và xoay vòng ở mỗi lần dùng; dùng lại một token đã xoay sẽ thu hồi cả chuỗi. Vì vậy nơi lưu phải tuần tự hóa việc refresh theo từng phiên và không bao giờ làm mất một lần xoay.

## Quyết định

Lưu phiên trong Durable Objects, nền SQLite, mỗi session id một object. Object nhất quán mạnh, nên một lần xoay refresh token không thể bị mất giữa hai địa điểm edge. Object nền SQLite có sẵn trên cả gói Workers Free và Paid, và một alarm làm phiên hết hạn.

Các phương án đã cân nhắc:

- **Durable Objects (được chọn).** Mỗi session id một object, nhất quán mạnh, hết hạn bằng alarm. Chi phí: một binding và một migration trong `wrangler.jsonc`.
- **Workers KV.** Đơn giản, nhưng nhất quán cuối cùng: một lần ghi có thể mất 60 giây hoặc hơn để tới các địa điểm khác, có thể làm hỏng refresh token đã xoay.
- **Cookie mã hóa.** Không cần nơi lưu, nhưng token đã mã hóa đi tới trình duyệt, trái với ý của FE-03, và còn giới hạn kích thước cookie.

Hợp đồng của phiên:

- Cookie có tiền tố `__Host-`, `HttpOnly`, `Secure`, `SameSite=Lax` và `Path=/` (SEC-04).
- Session id là 256 bit ngẫu nhiên. Token ở lại trong nơi lưu và không bao giờ tới trình duyệt.
- Request làm đổi trạng thái mang một token CSRF gắn với phiên (ADR 0014).
- Phiên hết hạn sau 14 ngày không hoạt động và 30 ngày tuyệt đối. Giới hạn không hoạt động bằng tuổi thọ của refresh token; giới hạn tuyệt đối chặn một cookie bị đánh cắp.
- Giao dịch đăng nhập ngắn hạn (state, nonce, PKCE verifier, đường dẫn quay lại) được giữ trong cùng nơi lưu tối đa 10 phút và chỉ đọc một lần, nên trình duyệt chỉ giữ các id ngẫu nhiên không mang nghĩa.
- Đăng xuất thu hồi refresh token, xóa object và gọi endpoint kết thúc phiên.

Dự phòng nếu Durable Objects không chạy được dưới công cụ preview và deploy của dự án: D1 với cột phiên bản và compare-and-swap cho việc refresh. Workers KV và token nằm trong cookie vẫn bị loại.

## Hệ quả

Việc xoay refresh token được object tuần tự hóa. Worker có thêm một binding Durable Object và một migration. Môi trường phát triển cục bộ và `vite preview` phải chạy được object; việc này được kiểm đầu tiên khi dựng BFF, và dự phòng ở trên áp dụng nếu nó thất bại. Rủi ro còn lại được chấp nhận: chưa có Content-Security-Policy dựa trên nonce cho đến Giai đoạn 9, và hành trình đã đăng nhập chạy cục bộ chứ không chạy trong CI, vì CI không có backend.

## Phương án đã loại

- Workers KV, vì nhất quán cuối cùng (xem trên).
- Cookie mã hóa chứa token, vì nó đưa token tới trình duyệt.
- Token trong bộ nhớ trình duyệt, đã bị loại từ ADR 0014.

## Nguồn

- [ADR 0011 Dùng Identity và OpenIddict](0011-use-identity-and-openiddict.md)
- [ADR 0014 Dùng TanStack Start trên Workers theo mô hình BFF](0014-use-tanstack-start-workers-bff.md)
- [Luật frontend](../rules/frontend.md)
- [Luật bảo mật](../rules/security.md)
- [Cloudflare: giá và gói của Durable Objects](https://developers.cloudflare.com/durable-objects/platform/pricing/)
- [Cloudflare: cách Workers KV hoạt động, tính nhất quán](https://developers.cloudflare.com/kv/concepts/how-kv-works/)
