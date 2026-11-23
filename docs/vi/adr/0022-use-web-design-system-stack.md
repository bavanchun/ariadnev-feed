---
source: docs/adr/0022-use-web-design-system-stack.md
source_sha256: c3856c16842f234b09b039a0509948e73f7da329b8b7036b5b2424e6fe0ed9f6
---

# 0022 Dùng stack design system cho web

## Trạng thái

Đã chấp thuận ngày 2026-11-23, do trưởng dự án duyệt theo quyền chủ dự án đã ủy quyền.

## Bối cảnh

Chủ dự án đã thiết kế prototype tương tác `frontend/prototypes/depth-v2/` và chọn nó làm hướng thiết kế. Diện mạo của nó (bố cục, khoảng cách, căn lề, kiểu chữ, màu, token) đã được duyệt, nên sản phẩm phải khớp với nó. Phần tương tác của prototype chỉ là bản nghiên cứu, nên sản phẩm nâng nó lên bằng chuyển động và phản hồi có chủ đích. Ứng dụng web cần một lớp component, chuyển động, icon, nạp dữ liệu, biểu đồ, font, service worker, client OIDC và công cụ test phục vụ mục tiêu đó, trong hai tầng giấy phép của ADR 0004 và bộ công cụ của ADR 0015.

## Quyết định

1. **Hướng thiết kế và token.** Depth v2 là hướng thiết kế được chọn. Các giá trị trong `tokens.css` của nó là nguồn token duy nhất (FE-06). Chúng được đưa vào `src/styles/tokens.css` và lộ ra cho Tailwind 4 qua `@theme`. Một test tương đương chặn việc trôi giá trị.
2. **Lớp component.** Các primitive của Base UI cùng component tự sở hữu trong `src/components/ui/`, chỉ tạo kiểu bằng token (sở hữu theo kiểu shadcn, không có theme shadcn sinh sẵn, không có thư viện component dựng kiểu sẵn). Phần còn lại của stack nằm trong bảng bên dưới.
3. **Chuyển động.** Chuyển động chỉ thể hiện trạng thái, không trang trí. Chỉ `transform` và `opacity` di chuyển; màu, viền và bóng có thể chuyển mờ dần. CSS transition lo hover, nhấn và trạng thái đơn giản. Motion lo layout, sự xuất hiện và biến mất, và cử chỉ. View Transitions API lo chuyển route và hiệu ứng đổi theme. Thời lượng và easing chỉ lấy từ token (`--dur-1` 120 ms, `--dur-2` 200 ms, `--dur-3` 320 ms, `--dur-4` 520 ms; `--ease-out`, `--ease-in`, `--ease-in-out`, `--ease-spring`). Không bao giờ có chuyển động ở: lần vẽ đầu tiên do máy chủ render, vòng focus, thông báo lỗi và kiểm tra hợp lệ, trực tiếp width, height, top hoặc left, vị trí cuộn, parallax và vòng lặp trang trí. Với `prefers-reduced-motion: reduce` hoặc cài đặt trong ứng dụng, mọi thời lượng thu về 0,01 ms, view transition bị bỏ qua và vòng lặp hiện trạng thái tĩnh (FE-07).
4. **Độ khớp.** Màn hình sản phẩm được so với prototype trong cùng một lần chạy Playwright, với dung sai riêng cho từng đích. Mỗi đích qua ba kiểm tra: tỉ lệ pixel lệch tổng thể, từng ô 32 px, và các cặp hình học cùng kiểu chữ. Nâng dung sai cần trưởng dự án duyệt, người giữ quyền chủ dự án đã ủy quyền trong giai đoạn này (TEST-02).
5. **Phạm vi Biome (ngoại lệ của một kiểm tra, CORE-13).** `prototypes/` nằm ngoài phạm vi lint và format của Biome, như mã sinh tự động, vì nó là bản tham chiếu đóng băng không được sửa. Ranh giới import (FE-08) vẫn được cưỡng chế. Do trưởng dự án duyệt theo quyền chủ dự án đã ủy quyền, 2026-11-23.
6. **`/kit`.** Route tài liệu design system có mặt trong mọi bản build, kèm `noindex` và biểu ngữ "sample content", với dữ liệu mẫu có nhãn, vì bộ test độ khớp chạy trên bản build production.
7. **Icon.** Lucide với nét 1,75 cùng các dấu hiệu thương hiệu tự vẽ. Ô icon bị che khi so các section; glyph nào đọc khác với của prototype thì được vẽ lại thành SVG tự sở hữu trên hình học của prototype.

Phiên bản và giấy phép được kiểm với npm registry ngày 2026-11-23. Khi triển khai, lấy bản mới nhất qua được ngưỡng tuổi bản phát hành của repo và ghi lại mọi khác biệt so với bảng này.

| Nhu cầu | Gói | Phiên bản | Giấy phép | Phương án đã loại |
|---|---|---|---|---|
| Primitive truy cập được, command palette (Autocomplete), toast, drawer | `@base-ui/react` | 1.9.0 | MIT | `radix-ui` kèm `cmdk`, `vaul` và `sonner`: hai stack overlay |
| Class theo biến thể | `class-variance-authority` | 0.7.1 | Apache-2.0 | Bảng biến thể viết tay |
| Nối class | `clsx` | 2.1.1 | MIT | Template string |
| Gộp class xung đột | `tailwind-merge` | 3.7.1 | MIT | Không gộp |
| Chuyển động | `motion` | 14.14.0 | MIT | GSAP: giấy phép không thuộc OSI và không nằm trong tầng nào |
| Chuyển route và theme | View Transitions API | trình duyệt | không | Motion cho chuyển route |
| Icon | `lucide-react` | 1.77.0 | ISC | Phosphor, Tabler |
| Trạng thái máy chủ | `@tanstack/react-query` | 5.108.2 | MIT | Chỉ dùng loader của Router |
| SSR của Router và Query | `@tanstack/react-router-ssr-query` | 1.167.3 | MIT | Tự dehydrate và hydrate |
| Kéo thả bento | `@dnd-kit/core`, `@dnd-kit/sortable`, `@dnd-kit/utilities` | 6.3.1, 10.0.0, 3.2.2 | MIT | `react-grid-layout`: mô hình layout khác và hỗ trợ bàn phím yếu |
| Biểu đồ | `d3-shape`, `d3-scale` dưới các component SVG tự sở hữu | 3.2.1, 4.0.3 | ISC | Recharts, visx |
| Font | `@fontsource-variable/plus-jakarta-sans`, `@fontsource-variable/jetbrains-mono`, `@fontsource-variable/big-shoulders` | 5.3.0 mỗi gói | OFL-1.1 (ADR 0024) | Google Fonts CDN |
| Service worker | `serwist`, `@serwist/vite` | 9.5.15 mỗi gói | MIT | `vite-plugin-pwa` |
| Client OIDC cho BFF | `oauth4webapi` | 3.8.9 | MIT | `arctic` |
| Test khả năng truy cập | `@axe-core/playwright` | 4.14.0 | MPL-2.0 | Lighthouse CI |
| So sánh hình ảnh | `pixelmatch`, `pngjs` | 8.0.0, 7.0.0 | ISC, MIT | Playwright `toHaveScreenshot` với baseline commit riêng cho từng hệ điều hành |

## Hệ quả

Sản phẩm có một họ component, một nguồn token và một bộ từ vựng chuyển động, nên màn hình đã khớp prototype sẽ giữ được độ khớp. Component tự sở hữu tốn công bảo trì mà một thư viện dựng kiểu sẵn sẽ gánh hộ. Bộ test độ khớp cần phục vụ prototype cạnh sản phẩm, nên thêm một máy chủ tĩnh chỉ dùng cho test. Loại Biome khỏi `prototypes/` nghĩa là prototype không bao giờ bị format lại; nó phải được review bằng diff, không phải bằng lint. Hai lựa chọn còn chưa được kiểm chứng cho đến khi triển khai: `@serwist/vite` với bản build đa môi trường của TanStack Start, và tùy chọn view transition của Router khi hydrate SSR. Mỗi cái có phương án dự phòng được ghi trong kế hoạch triển khai nó.

## Phương án đã loại

- Radix kèm cmdk, Vaul và Sonner. Cần thêm ba thư viện cho palette, drawer và toast, tức hai stack overlay.
- GSAP. Giấy phép của nó không được OSI công nhận và không nằm trong tầng nào.
- Phosphor và Tabler. Hình học glyph khác với tên và nét Lucide của prototype.
- `react-grid-layout`. Cách đặt x/y có nén khác với các span có thứ tự của prototype.
- Recharts và visx. Diện mạo và DOM mặc định của chúng khó đưa về biểu đồ SVG đặc thù của prototype.
- Google Fonts CDN. Thêm một request bên thứ ba ở mỗi lượt truy cập; làm hỏng PWA ngoại tuyến.
- `vite-plugin-pwa`. Nó xây trên Workbox, vốn đã chậm bảo trì.
- Baseline ảnh chụp commit riêng cho từng hệ điều hành. Chúng so sản phẩm với chính nó, không so với prototype.

## Nguồn

- [ADR 0004 Áp dụng hai tầng giấy phép](0004-apply-two-licence-tiers.md)
- [ADR 0014 Dùng TanStack Start trên Workers theo mô hình BFF](0014-use-tanstack-start-workers-bff.md)
- [ADR 0015 Dùng bộ công cụ frontend](0015-use-frontend-toolchain.md)
- [ADR 0024 Cho phép OFL-1.1 cho gói font](0024-allow-ofl-for-font-packages.md)
- [Luật frontend](../rules/frontend.md)
