---
source: docs/adr/0007-build-dispatcher-outbox-and-consumer.md
source_sha256: 2e957a3d55f041ded89173dd2b78246e2c4dad2e6ad44008b5f17a3a0eb6771a
---

# 0007 Tự viết dispatcher, outbox và consumer

## Trạng thái

Đã chấp thuận ngày 2026-11-22.

## Bối cảnh

Nền móng cần định tuyến command và query trong tiến trình, đồng thời giao sự kiện tin cậy giữa hai host. Chính sách giấy phép loại một số framework thường dùng. Số loại thông điệp ban đầu còn ít.

## Quyết định

Tự viết dispatcher gọn, outbox giao dịch và publisher, consumer RabbitMQ trong Giai đoạn 0. Đặt handler của command và query ở tầng Application. Lưu sự kiện và thay đổi trạng thái trong cùng giao dịch. Dùng xác nhận của publisher và inbox để việc gửi lại không lặp hiệu ứng của consumer.

## Hệ quả

Nhóm dự án chịu trách nhiệm về thử lại và giao thông điệp. Broker có thể giao lại, vì vậy cần kiểm tra rằng phát lại chỉ tạo một hiệu ứng đã commit và rollback không để lại bản ghi outbox. Giai đoạn 1A dùng nền này để thu thập RSS lần đầu.

## Phương án đã loại

- MediatR và MassTransit. Chính sách giấy phép loại các nhóm gói này.
- Dùng Wolverine ngay. Giữ Wolverine làm phương án dự phòng có giấy phép dễ dãi nếu saga, lập lịch hoặc nhiều giao thức vận chuyển làm cho việc duy trì lớp tự viết trở nên quá tốn công.

## Nguồn

- [Kế hoạch nền móng](../../../plans/261122-1512-foundation-scaffold-and-governance/plan.md)
- [Phase khung backend](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-03-backend-scaffold.md)
- [Nghiên cứu bộ công cụ backend](../../../plans/reports/researcher-261122-2159-dotnet-backend-stack.md)
- [ADR 0004](0004-apply-two-licence-tiers.md)
