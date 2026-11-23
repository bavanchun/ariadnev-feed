---
source: docs/adr/0015-use-frontend-toolchain.md
source_sha256: 8cee63f8f3c12ac46685c752db42f067c8356f9c848e5e24664e5175c7877a88
---

# 0015 Chọn chuỗi công cụ frontend

## Trạng thái

Đã chấp thuận ngày 2026-11-22.

## Bối cảnh

Web cần các công cụ tương thích để định dạng, kiểm kiểu, kiểm thử, sinh client và render song ngữ ở máy chủ. TypeScript 7 thiếu API trình biên dịch mà một số công cụ cần.

## Quyết định

Dùng Biome để lint và định dạng, TypeScript để kiểm kiểu, Vitest và Playwright để kiểm thử, Orval để sinh client fetch và schema Zod, Paraglide để sinh bản dịch có kiểu. Khung frontend đã kiểm chứng các phiên bản ghim sau đây vào ngày 2026-11-22.

| Công cụ | Phiên bản |
|---|---|
| Biome | 2.6.8 |
| TypeScript | 7.0.2 |
| `@tanstack/react-router` | 1.170.46 |
| Vitest | 5.1.1 |
| Playwright | 1.65.1 |
| Orval | 8.48.0 |
| Paraglide | 3.2.2 |

## Hệ quả

- TypeScript 7.0.2 vượt qua kiểm kiểu, sinh route TanStack, biên dịch Paraglide, sinh client bằng Orval từ hợp đồng mẫu OpenAPI 3.1, build, Biome, Vitest và Playwright mà không cần alias trình biên dịch. Nếu sau này một công cụ cần API trình biên dịch, chỉ gắn alias `@typescript/typescript6` cho công cụ đó. Nếu hơn ba công cụ cần alias, chuyển cả dự án về TypeScript 6. Nghiên cứu ngày 2026-11-22 xác định bản 6.0.2 trên dòng dự phòng.
- Khung frontend ghim Router 1.170.46 vì TanStack Start 1.169.7 phụ thuộc đúng phiên bản đó. Khung ghim Orval 8.48.0 vì pnpm từ chối bản 8.49.0 khi bản này mới phát hành khoảng ba giờ, chưa đủ tuổi tối thiểu. Orval vẫn chịu kiểm tra tuổi phát hành. Khi bản 8.49.0 đáp ứng điều kiện, việc nâng lên bản đó chỉ cần đổi một dòng ghim phiên bản.
- Giữ `nodejs_compat` ở trạng thái tắt. Khi đặt `main` thành `src/server.ts` trong `wrangler.jsonc`, runtime Workers chạy middleware Paraglide. Kiểm tra chọn ngôn ngữ và xử lý yêu cầu đồng thời đều đạt khi tắt cờ. Điểm vào máy chủ mặc định của framework bỏ qua middleware này.
- Luật `noRestrictedImports` của Biome chặn import tĩnh, import chỉ để chạy tác dụng phụ và import động từ `src/` sang `prototypes/`, giữ các prototype thiết kế ngoài ứng dụng.

## Phương án đã loại

- Dùng typescript-eslint với stack TypeScript 7 ban đầu. Dải phiên bản tương thích tại thời điểm nghiên cứu chưa bao gồm trình biên dịch đó.
- Chọn openapi-typescript để sinh client ngay từ đầu. Phụ thuộc vào API trình biên dịch gây xung đột với lựa chọn TypeScript ban đầu. Đầu ra fetch của Orval phù hợp với ranh giới phía máy chủ.

## Nguồn

- [Nghiên cứu frontend và quản trị](../../../plans/reports/researcher-261122-2159-frontend-infra-governance.md)
- [Phase khung frontend](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-04-frontend-scaffold.md)
- [PR khung frontend và kết quả kiểm chứng](https://github.com/bavanchun/ariadnev-feed-frontend/pull/1)
