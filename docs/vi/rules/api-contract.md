---
source: docs/rules/api-contract.md
source_sha256: 629db2527bfdf646c3b2c2a1843253994ef0a65ccc7f0ad42c8fa6cfe41debd2
---
# Luật hợp đồng API

Nhóm API. Áp dụng cho repo `backend` (bên sinh) và repo `frontend` (bên dùng).

| Mã | Luật | Lý do | Cưỡng chế bằng |
|---|---|---|---|
| API-01 | Mọi đường dẫn route bắt đầu bằng `/v1`. Thay đổi phá vỡ phát hành thành `/v2`; `/v1` vẫn chạy cho đến khi lộ trình cho nghỉ. | Client ghim một phiên bản và không bị vỡ mỗi lần deploy. | Test hợp đồng; so khác biệt OpenAPI. |
| API-02 | Trả về `application/prs.hal-forms+json` hoặc `application/hal+json` và tôn trọng thương lượng nội dung giữa hai loại, trừ quan hệ `liveUpdates`, trả về `text/event-stream` như [ADR 0038](../adr/0038-deliver-ranking-changes-over-server-sent-events.md) mô tả. | Agent và client sinh tự động khám phá hành động từ media type. | Test hợp đồng; test tích hợp. |
| API-03 | Tài nguyên mang `_links`; tài nguyên liên quan nằm trong `_embedded`; hành động khả dụng kèm trường nhập nằm trong `_templates`. Mọi tài nguyên có link `self`. | Hypermedia mức 3 cho client đi theo link thay vì ghi cứng đường dẫn. | Test hợp đồng trên tài nguyên gốc; review với tài nguyên mới. |
| API-04 | Lỗi dùng Problem Details theo RFC 9457 (`application/problem+json`). | Một dạng lỗi cho mọi client. | Test tích hợp; review. |
| API-05 | Tập hợp phân trang bằng cursor mờ, không bao giờ bằng offset. | Offset bị trôi và chậm trên bảng lớn. | Test tích hợp (`FeedApiTests`, `FeedReadModelIntegrationTests`); review endpoint tập hợp mới. |
| API-06 | Tài nguyên cache được gửi `ETag` và tôn trọng `If-None-Match`. | Kiểm tra lại rẻ ở edge và trong trình duyệt. | Test tích hợp (`HypermediaTests`, `FeedApiTests`); review. |
| API-07 | Route có giới hạn tần suất gửi các trường header giới hạn tần suất của IETF, và `Retry-After` khi trả 429. | Client biết lùi lại mà không phải đoán. | Test tích hợp; review. |
| API-08 | Tài liệu OpenAPI 3.1 được sinh lúc build và commit tại `api/openapi/v1.json` trong `backend`. Không ai viết tay. | Tài liệu là hợp đồng; sinh tự động giữ nó luôn bằng code. | Job CI `contract` ở `backend` (sinh lại rồi so khác biệt). |
| API-09 | Đổi hợp đồng theo thứ tự: backend đổi trước; `oasdiff breaking` kiểm tài liệu mới so với nhánh đích; rồi `frontend` chạy `api:sync` và sinh lại client. Client frontend là do sinh ra, không bao giờ viết tay. | Đổi theo một chiều ngăn hai repo trôi khỏi nhau. | Job CI `contract` ở cả hai repo; `check-conformance.sh` so hai bản. |

Problem type riêng của API này là một URI tuyệt đối dạng `https://feed.ariadnev.com/problems/<slug>`, ví dụ `https://feed.ariadnev.com/problems/ranking-not-published`. Client rẽ nhánh theo `type`, không bao giờ theo `title` hay `detail`, nên một type đã công bố không bao giờ đổi tên trong `/v1`.

File `.policy/contracts/openapi-seed-v1.json` là hợp đồng khởi đầu: nó chỉ mô tả `GET /v1`. `frontend` bắt đầu từ đó, và lần `api:sync` đầu tiên với backend thật sẽ thay nó.

Các endpoint giao thức OpenID Connect dưới `/v1/connect` và `/v1/.well-known` được mô tả bởi tài liệu OpenID Connect discovery (`/v1/.well-known/openid-configuration`), không nằm trong OpenAPI.
