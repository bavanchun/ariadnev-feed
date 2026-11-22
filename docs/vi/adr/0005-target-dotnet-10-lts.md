---
source: docs/adr/0005-target-dotnet-10-lts.md
source_sha256: c2330ac2cd5c5c13afeaf00893937d06718cec4de5bcfed16da63b2b6dd56d37
---

# 0005 Chọn .NET 10 LTS

## Trạng thái

Đã chấp thuận ngày 2026-11-22.

## Bối cảnh

API công khai và worker thu thập cần framework ổn định với các dòng gói tương thích. Khi rà soát ngày 2026-11-22, .NET 10 là LTS và .NET 11 là STS. Cả hai có cùng ngày hết hỗ trợ đã công bố là 2028-11-14.

## Quyết định

Đặt target backend là `net10.0`. Giữ ASP.NET Core, trình sinh OpenAPI và EF Core ở dòng tương thích với .NET 10. Lên kế hoạch nâng lên .NET 12 LTS trong thời gian hỗ trợ chồng lấn khi công cụ và phụ thuộc ổn định đã sẵn sàng.

## Hệ quả

Backend sinh OpenAPI 3.1 và có thể dùng các gói ổn định đã được đánh giá cho target này. Khi nâng phiên bản cần kiểm tra riêng tính tương thích của hợp đồng, các gói và cách triển khai.

## Phương án đã loại

- .NET 11 STS, đã rà soát ngày 2026-11-22. Bản này bổ sung tính năng EF Core và OpenAPI mới, nhưng có ít phụ thuộc đã kiểm chứng hơn và thời gian hỗ trợ bằng .NET 10.
- Theo từng bản STS. Thêm một chu kỳ nâng cấp mang lại ít lợi ích cho giai đoạn nền móng.

## Nguồn

- [Kế hoạch nền móng](../../../plans/261122-1512-foundation-scaffold-and-governance/plan.md)
- [Nghiên cứu bộ công cụ backend](../../../plans/reports/researcher-261122-2159-dotnet-backend-stack.md)
- [Phase khung backend](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-03-backend-scaffold.md)
