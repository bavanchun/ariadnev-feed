---
source: docs/adr/0006-share-clean-architecture-layers.md
source_sha256: 437a2d7f0cff10c84ba918fe8791442316c3e047364691478e89a4b1313cf2ee
---

# 0006 Dùng chung các tầng Clean Architecture cho hai host

## Trạng thái

Đã chấp thuận ngày 2026-11-22.

## Bối cảnh

REST API và worker thu thập có vai trò vận hành riêng. Ở quy mô dự án, nghiệp vụ và hạ tầng của chúng có nhiều phần chung.

## Quyết định

Dùng hai host `Api` và `Ingestion` cùng các project `Domain`, `Application` và `Infrastructure`. Chia mỗi tầng theo module và chỉ nạp các module cần cho từng host. Hai host dùng một database PostgreSQL, với một schema cho mỗi module. Chỉ module sở hữu mới ghi vào schema của mình.

## Hệ quả

Dùng chung tầng giúp tránh nhân đôi nghiệp vụ, còn quyền sở hữu schema giữ ranh giới giữa các module. Có thể triển khai hai host độc lập. Database và lịch sử migration là phần cần phối hợp khi vận hành. Hai host trao đổi qua gRPC và RabbitMQ. Xem [hướng phụ thuộc giữa các project](../architecture/overview.md#hướng-phụ-thuộc-giữa-các-project-backend).

## Phương án đã loại

- Mỗi host có bộ tầng riêng. Cách này lặp lại hành vi chung và tăng công phối hợp khi thay đổi.
- Mỗi dịch vụ có một database. Cách này tăng chi phí vận hành và duy trì tính nhất quán khi chưa cần lưu trữ riêng.

## Nguồn

- [Kế hoạch nền móng](../../../plans/261122-1512-foundation-scaffold-and-governance/plan.md)
- [Phase khung backend](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-03-backend-scaffold.md)
- [Phase bộ luật workspace](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-01-workspace-rulebook.md)
