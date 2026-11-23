---
source: docs/rules/frontend.md
source_sha256: c3465ddc390cf4ab55f59b71bc99de80feaf43aacc8ebbb4747c7f033ce9f4f4
---
# Luật frontend

Nhóm FE. Áp dụng cho repo `frontend` (TanStack Start trên Cloudflare Workers).

| Mã | Luật | Lý do | Cưỡng chế bằng |
|---|---|---|---|
| FE-01 | Dựng app bằng TanStack Start và render phía server (SSR). | Lần vẽ đầu và trình thu thập cần HTML; cache ở edge cần render từ server. | Scaffold và build ở job CI `verify`; review. |
| FE-02 | Trình duyệt không bao giờ gọi backend. Nó chỉ gọi server function, và các hàm đó gọi backend (backend-for-frontend). | Backend không với tới được từ script của trang, và token ở lại phía server. | Review; test e2e khẳng định không có request thẳng tới backend. |
| FE-03 | Access token và refresh token không bao giờ xuống trình duyệt. Trình duyệt chỉ giữ cookie phiên `HttpOnly`. | Script bị chèn vào trang không đánh cắp được thứ trang không bao giờ thấy. | Review; test e2e soi vùng lưu trữ phía client và các phản hồi. |
| FE-04 | Client API được sinh từ tài liệu OpenAPI đã commit và không bao giờ viết hay sửa tay. | Client không thể trôi khỏi hợp đồng (API-09). | Job CI `contract` (sinh lại rồi so khác biệt). |
| FE-05 | Không có chuỗi giao diện ghi cứng. Mọi chuỗi lấy từ bộ thông điệp, bằng tiếng Việt và tiếng Anh. | Giao diện song ngữ vỡ ngay khi một chuỗi lách qua bộ thông điệp. | Khoá thông điệp có kiểu làm kiểm tra kiểu đỏ; quy tắc lint khi có; review. |
| FE-06 | Token thiết kế (màu, thang chữ, khoảng cách, chuyển động) chỉ định nghĩa ở đúng một nơi và được dùng qua định nghĩa đó. | Token trung tính dùng chung giúp các sản phẩm Ariadnev khác dùng lại. | Review; kiểm trùng token được thêm khi design system hoàn thành. |
| FE-07 | Mọi hiệu ứng chuyển động tôn trọng `prefers-reduced-motion`. | Chuyển động không được gây hại cho người đã tắt nó. | Kiểm e2e khi bật giảm chuyển động; review. |
| FE-08 | Prototype nằm trong `prototypes/` và không bao giờ được import từ `src/`. | Prototype là công cụ hỗ trợ thiết kế, không phải code sản phẩm. | Quy tắc ranh giới import trong lint; review. |

Phần chỉ có review, và vì sao: FE-02, FE-03, FE-06 phụ thuộc vào cách code được viết, không phải một mẫu file mà linter hiện nay nhận ra. Mỗi luật sẽ có kiểm tra tự động ngay khi có code thật đầu tiên để thử.
