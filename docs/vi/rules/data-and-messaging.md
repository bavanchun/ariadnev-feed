---
source: docs/rules/data-and-messaging.md
source_sha256: 37aff47eb98ff73a30c858be5ee26d5cd1bf80a3867af873fbc13e2a7d4a0470
---
# Luật dữ liệu và nhắn tin

Nhóm DATA. Áp dụng cho repo `backend`.

| Mã | Luật | Lý do | Cưỡng chế bằng |
|---|---|---|---|
| DATA-01 | Dùng một database PostgreSQL. Mỗi module sở hữu một schema, và chỉ module sở hữu được ghi vào đó. Nhiều `DbContext` của các module dùng chung một kết nối theo phạm vi và tham gia một transaction chung (`UnitOfWork`) để các lần ghi xuyên schema commit hoặc rollback nguyên tử. | Các tầng dùng chung cần một database; quyền sở hữu schema giữ cho module tách được trong khi vẫn bảo toàn tính nguyên tử cho trạng thái và outbox/inbox. | `SchemaOwnershipTests` và `FeedModuleTests` trong `AriadnevFeed.ArchitectureTests`; `SharedTransactionTests` trong `AriadnevFeed.Ingestion.IntegrationTests`; review migration và SQL thuần. |
| DATA-02 | Khoá chính là UUID v7, sinh phía ứng dụng. | Khoá có thứ tự thời gian đánh index tốt và không cần khứ hồi tới database. | Quy ước khoá trong `DbContext`; review. |
| DATA-03 | Đổi schema bằng migration EF Core. Bảng phân vùng viết bằng SQL trong migration. | Model vẫn là nguồn sự thật; phân vùng là thứ EF không diễn đạt được. | `tools/check-migrations.sh` ở job CI `build`; review. |
| DATA-04 | Sao lưu database trước mọi thay đổi schema hoặc dữ liệu. | Migration hỏng chỉ khôi phục được nếu có bản sao lưu. | Review; bước trong runbook của danh mục kiểm phát hành. |
| DATA-05 | Phát sự kiện qua outbox, ghi trong cùng transaction với thay đổi trạng thái, kèm giới hạn thử lại và đỗ các dòng không phát được (sau 10 lần thử) để các dòng sau tiếp tục chảy. Consumer idempotent qua bảng inbox, đẩy thẳng tin độc hại sang dead-letter ở lần giao đầu tiên, và giới hạn số lần thử lại lỗi tạm thời qua `platform.events.retry` trước khi đẩy sang `platform.events.dead` (sau 5 lần giao). | Việc giao tin là ít nhất một lần; giới hạn thử lại, dead-letter và đỗ outbox ngăn một tin lỗi làm kẹt luồng, còn inbox làm kết quả xử lý có hiệu lực đúng một lần. | `MessagingTests`, `InboxDeliveryTests`, `OutboxDeliveryTests`, `SharedTransactionTests` và `FeedReadModelIntegrationTests` trong `AriadnevFeed.Ingestion.IntegrationTests`. |
| DATA-06 | Đánh phiên bản cho mọi package `.proto` (ví dụ `ingestion.v1`) và không bao giờ tái sử dụng số field. | Dịch vụ cũ và mới phải còn đọc được tin của nhau. | Review; kiểm thay đổi phá vỡ của proto khi được thêm vào CI. |

Phần chỉ có review, và vì sao: DATA-04 không công cụ nào thấy được vì sao lưu là một hành động trên database, không phải một file trong repo; DATA-06 có công cụ phù hợp (bộ lint thay đổi phá vỡ của proto) nhưng chưa được chọn.
