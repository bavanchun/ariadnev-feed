---
source: docs/rules/data-and-messaging.md
source_sha256: 78f0d708f18becf2ade9def60714092bba2c69a8b33731e2abf26e4e9328fad7
---
# Luật dữ liệu và nhắn tin

Nhóm DATA. Áp dụng cho repo `backend`.

| Mã | Luật | Lý do | Cưỡng chế bằng |
|---|---|---|---|
| DATA-01 | Dùng một database PostgreSQL. Mỗi module sở hữu một schema, và chỉ module sở hữu được ghi vào đó. | Các tầng dùng chung cần một database; quyền sở hữu schema giữ cho module tách được. | Project test kiến trúc; review migration. |
| DATA-02 | Khoá chính là UUID v7, sinh phía ứng dụng. | Khoá có thứ tự thời gian đánh index tốt và không cần khứ hồi tới database. | Quy ước khoá trong `DbContext`; review. |
| DATA-03 | Đổi schema bằng migration EF Core. Bảng phân vùng viết bằng SQL trong migration. | Model vẫn là nguồn sự thật; phân vùng là thứ EF không diễn đạt được. | Kiểm migration ở job CI `build`; review. |
| DATA-04 | Sao lưu database trước mọi thay đổi schema hoặc dữ liệu. | Migration hỏng chỉ khôi phục được nếu có bản sao lưu. | Review; bước trong runbook của danh mục kiểm phát hành. |
| DATA-05 | Phát sự kiện qua outbox, ghi trong cùng transaction với thay đổi trạng thái. Consumer idempotent qua bảng inbox. | Việc giao tin là ít nhất một lần; inbox làm cho kết quả xử lý có hiệu lực đúng một lần. | Test tích hợp cho outbox và inbox. |
| DATA-06 | Đánh phiên bản cho mọi package `.proto` (ví dụ `ingestion.v1`) và không bao giờ tái sử dụng số field. | Dịch vụ cũ và mới phải còn đọc được tin của nhau. | Review; kiểm thay đổi phá vỡ của proto khi được thêm vào CI. |

Phần chỉ có review, và vì sao: DATA-04 không công cụ nào thấy được vì sao lưu là một hành động trên database, không phải một file trong repo; DATA-06 có công cụ phù hợp (bộ lint thay đổi phá vỡ của proto) nhưng chưa được chọn.
