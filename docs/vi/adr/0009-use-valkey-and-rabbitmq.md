---
source: docs/adr/0009-use-valkey-and-rabbitmq.md
source_sha256: 28d6cf0dbf0987d19f22e63bf1ff38eaeb71b04e2563d1d4672e4306962a4a97
---

# 0009 Dùng Valkey và RabbitMQ

## Trạng thái

Đã chấp thuận ngày 2026-11-22.

## Bối cảnh

Backend cần cache độ trễ thấp cho dữ liệu dẫn xuất và giới hạn tần suất, cùng một broker giao sự kiện thu thập bền vững.

## Quyết định

Dùng Valkey làm cache và giữ `StackExchange.Redis` làm client ứng dụng. Dùng RabbitMQ chuyển sự kiện giữa hai host. Nghiên cứu backend ngày 2026-11-22 xác nhận các bản Valkey 9.2.0 và `StackExchange.Redis` 3.4.35. Phạm vi kiểm chứng chưa bao gồm toàn bộ lệnh.

## Hệ quả

Client dùng giao thức tương thích nên ứng dụng vẫn dùng được hệ sinh thái client hiện có cùng máy chủ cache theo giấy phép BSD. Kiểm thử các lệnh ứng dụng thực sự dùng. Cách RabbitMQ giao thông điệp cần cơ chế chống xử lý trùng trong [ADR 0007](0007-build-dispatcher-outbox-and-consumer.md).

## Phương án đã loại

- Redis 8, đã rà soát ngày 2026-11-22. Các lựa chọn giấy phép dẫn đến quyết định dùng Valkey trong [ADR 0004](0004-apply-two-licence-tiers.md).
- Kafka. Luồng thu thập với hai host chưa cần nhật ký phân tán.

## Nguồn

- [Hợp đồng brainstorm nền móng](../../../plans/reports/brainstorm-261122-1931-ariadnevfeed-foundation.md)
- [Nghiên cứu bộ công cụ backend](../../../plans/reports/researcher-261122-2159-dotnet-backend-stack.md)
- [Phase khung backend](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-03-backend-scaffold.md)
