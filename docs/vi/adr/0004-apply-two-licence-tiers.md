---
source: docs/adr/0004-apply-two-licence-tiers.md
source_sha256: 68d110ef26e49154ad3e31496a9271d544804771e08f335430b605530b9da606
---

# 0004 Áp dụng chính sách giấy phép hai tầng

## Trạng thái

Đã chấp thuận ngày 2026-11-22.

## Bối cảnh

Các thư viện ứng dụng cần tiếp tục dùng được khi AriadnevFeed mở public. Dịch vụ độc lập và công cụ phát triển có cách phân phối khác với phần mềm sản phẩm.

## Quyết định

Chấp nhận MIT, Apache-2.0, BSD, ISC, PostgreSQL và MPL-2.0 cho thư viện liên kết vào mã ứng dụng. Cho phép giấy phép được OSI công nhận với dịch vụ và công cụ chạy độc lập, giữ nguyên mã nguồn, theo các ngoại lệ chung của dự án về giấy phép thương mại, BSL, SSPL, RSAL, SSAL và giấy phép chỉ cho dùng phi thương mại. Các nhóm gói bị cấm theo tên áp dụng ở mọi phiên bản.

## Hệ quả

Tầng công cụ độc lập cho phép dùng k6 và bộ Grafana theo AGPL, cũng như máy chủ RabbitMQ theo MPL. Gói policy cung cấp danh sách cho phép và danh sách cấm khi kiểm tra. Hạ phiên bản một thư viện bị cấm theo tên vẫn giữ nguyên nhóm gói đó trong stack.

## Phương án đã loại

| Phụ thuộc đã loại | Lý do |
|---|---|
| MediatR và AutoMapper | Các bản gần đây dùng RPL hoặc điều khoản thương mại nằm ngoài tầng thư viện liên kết. |
| MassTransit | Dòng chính tại thời điểm rà soát đã chuyển sang giấy phép thương mại. |
| FluentAssertions | Các bản gần đây dùng Xceed Community Licence có hạn chế sử dụng thương mại. |
| SonarAnalyzer.CSharp | SSAL cho xem mã nguồn theo các điều khoản nằm ngoài chính sách. |
| Terraform | BSL nằm ngoài chính sách. |
| Redis 8 | Đã rà soát các lựa chọn RSAL, SSPL và AGPL ngày 2026-11-22. Valkey là phương án thay thế có giấy phép dễ dãi. |

Chỉ cho phép giấy phép dễ dãi ở cả hai tầng cũng sẽ loại các công cụ độc lập cần thiết, gồm bộ quan sát theo AGPL.

## Nguồn

- [Phase bộ luật workspace](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-01-workspace-rulebook.md)
- [Nghiên cứu bộ công cụ backend](../../../plans/reports/researcher-261122-2159-dotnet-backend-stack.md)
- [Nghiên cứu frontend và quản trị](../../../plans/reports/researcher-261122-2159-frontend-infra-governance.md)
