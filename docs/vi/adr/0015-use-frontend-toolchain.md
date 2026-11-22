---
source: docs/adr/0015-use-frontend-toolchain.md
source_sha256: 41a02fc31e44b9825d16e9b53749725aa0f4e2b544513645344a8e860b8e5e85
---

# 0015 Chọn chuỗi công cụ frontend

## Trạng thái

Đã chấp thuận ngày 2026-11-22.

## Bối cảnh

Web cần các công cụ tương thích để định dạng, kiểm kiểu, kiểm thử, sinh client và render song ngữ ở máy chủ. TypeScript 7 thiếu API trình biên dịch mà một số công cụ cần.

## Quyết định

Dùng Biome để lint và định dạng, TypeScript để kiểm kiểu, Vitest và Playwright để kiểm thử, Orval để sinh client fetch và schema Zod, Paraglide để sinh bản dịch có kiểu. Nghiên cứu đã kiểm chứng các phiên bản sau ngày 2026-11-22.

| Công cụ | Phiên bản |
|---|---|
| Biome | 2.6.8 |
| TypeScript | 7.0.2 |
| Vitest | 5.1.1 |
| Playwright | 1.65.1 |
| Orval | 8.49.0 |
| Paraglide | 3.2.2 |

## Hệ quả

Khung frontend cần thử đồng thời sinh route, Paraglide, Orval, Vitest và build. Gắn alias `@typescript/typescript6` riêng cho từng công cụ cần API trình biên dịch. Nếu hơn ba công cụ cần alias, chuyển cả dự án về TypeScript 6. Nghiên cứu ngày 2026-11-22 xác định bản 6.0.2 trên dòng dự phòng. Thử khi tắt `nodejs_compat` trước và chỉ bật nếu runtime Workers yêu cầu. Khi kiểm khung, ghi bảng kết quả, alias hoặc phương án lùi nếu có, và quyết định về cờ cùng lý do.

## Phương án đã loại

- Dùng typescript-eslint với stack TypeScript 7 ban đầu. Dải phiên bản tương thích tại thời điểm nghiên cứu chưa bao gồm trình biên dịch đó.
- Chọn openapi-typescript để sinh client ngay từ đầu. Phụ thuộc vào API trình biên dịch gây xung đột với lựa chọn TypeScript ban đầu. Đầu ra fetch của Orval phù hợp với ranh giới phía máy chủ.

## Nguồn

- [Nghiên cứu frontend và quản trị](../../../plans/reports/researcher-261122-2159-frontend-infra-governance.md)
- [Phase khung frontend](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-04-frontend-scaffold.md)
