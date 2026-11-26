---
source: docs/rules/frontend.md
source_sha256: 5a3c7963996fcf408f2376b8ec81709177383af438ba2a89bee10410c916cbf1
---
# Luật frontend

Nhóm FE. Áp dụng cho repo `frontend` (TanStack Start trên Cloudflare Workers).

| Mã | Luật | Lý do | Cưỡng chế bằng |
|---|---|---|---|
| FE-01 | Dựng app bằng TanStack Start và render phía server (SSR). | Lần vẽ đầu và trình thu thập cần HTML; cache ở edge cần render từ server. | Scaffold và build ở job CI `verify`; review. |
| FE-02 | Trình duyệt không bao giờ gọi backend. Nó chỉ gọi server function, và các hàm đó gọi backend (backend-for-frontend). | Backend không với tới được từ script của trang, và token ở lại phía server. | `tests/unit/bff-server-only.test.ts` và dấu server-only làm `pnpm build` đỏ khi code client import (job CI `verify`); `tests/e2e/bff/bff.spec.ts`: không request nào rời origin của ứng dụng trên trang trạng thái khi chưa cấu hình API (các job CI `e2e`); với backend local, `tests/e2e/journey/` kiểm feed và luồng đã đăng nhập (chỉ chạy local, không chạy trong CI); review. |
| FE-03 | Access token và refresh token không bao giờ xuống trình duyệt. Trình duyệt chỉ giữ cookie phiên `HttpOnly`. | Script bị chèn vào trang không đánh cắp được thứ trang không bao giờ thấy. | `tests/unit/bff-server-only.test.ts` (không có tên token trong `src/lib/query/` hay `src/routes/`); `tests/e2e/bff/bff.spec.ts` (không có token trong vùng lưu trữ phía client và không có tên chỉ dành cho máy chủ trong các script mà trang giới thiệu (`/`) tham chiếu, khi không có phiên); với backend local, `tests/e2e/journey/signed-in.spec.ts` kiểm vùng lưu trữ, phản hồi và cookie phiên của người đã đăng nhập (chỉ chạy local, không chạy trong CI); review. |
| FE-04 | Client API được sinh từ tài liệu OpenAPI đã commit và không bao giờ viết hay sửa tay. | Client không thể trôi khỏi hợp đồng (API-09). | Job CI `contract` (sinh lại rồi so khác biệt). |
| FE-05 | Không có chuỗi giao diện ghi cứng. Mọi chuỗi lấy từ bộ thông điệp, bằng tiếng Việt và tiếng Anh. | Giao diện song ngữ vỡ ngay khi một chuỗi lách qua bộ thông điệp. | Khoá thông điệp có kiểu làm kiểm tra kiểu đỏ; quy tắc lint khi có; review. |
| FE-06 | Token thiết kế (màu, thang chữ, khoảng cách, chuyển động) chỉ định nghĩa ở đúng một nơi và được dùng qua định nghĩa đó. | Token trung tính dùng chung giúp các sản phẩm Ariadnev khác dùng lại. | `tests/unit/tokens.test.ts` (`src/styles/tokens.css` bằng token của prototype), `no-raw-colours.test.ts`, `no-arbitrary-values.test.ts` và `motion-tokens.test.ts` trong `tests/unit/` (job CI `verify`); review. |
| FE-07 | Mọi hiệu ứng chuyển động tôn trọng `prefers-reduced-motion`. | Chuyển động không được gây hại cho người đã tắt nó. | Project Playwright `reduced-motion`: các spec gắn thẻ `@motion` chạy với `prefers-reduced-motion: reduce` (các job CI `e2e`); review. |
| FE-08 | Prototype nằm trong `prototypes/` và không bao giờ được import từ `src/`. | Prototype là công cụ hỗ trợ thiết kế, không phải code sản phẩm. | Quy tắc ranh giới import trong lint; review. |

FE-02, FE-03, FE-06 và FE-07 có các kiểm tra tự động nêu trên trong repo frontend, còn lại vẫn do review: CI không có backend nên các kiểm tra cần đăng nhập thật chỉ chạy local; kiểm tra trên trình duyệt chỉ phủ những trang và hiệu ứng nó đi qua; và các test token không đánh giá được mọi cách một giá trị thiết kế có thể bị lặp.
