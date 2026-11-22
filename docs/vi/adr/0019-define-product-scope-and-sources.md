---
source: docs/adr/0019-define-product-scope-and-sources.md
source_sha256: ef31235e8597ac841c00fd9f466e9db702fb009e3ec374ea9a1921d64ab6999f
---

# 0019 Xác định phạm vi sản phẩm và điều kiện dùng nguồn

## Trạng thái

Đã chấp thuận ngày 2026-11-22.

## Bối cảnh

AriadnevFeed là sản phẩm public song ngữ cho lập trình viên. Xếp hạng và feed tin dựa trên các nguồn khác nhau về độ đầy đủ, điều khoản sử dụng lại và giới hạn truy cập.

## Quyết định

Cung cấp feed tin công nghệ chọn lọc, xếp hạng repo tăng trưởng, lưu repo và bộ sưu tập, bản tin hằng ngày, AI tuỳ chọn dùng key cá nhân và giao diện dành cho agent. Giữ ngôn ngữ gốc của tin và lưu metadata, trích đoạn được phép và liên kết gốc. Dùng snapshot số sao từ GitHub API để tính tăng trưởng, dùng Search API và GH Archive để tìm ứng viên. GH Archive chỉ là tín hiệu gợi ý. GitLab vẫn nằm trong phạm vi nguồn dữ liệu repo và có hạn mức API riêng.

## Hệ quả

Làm các tích hợp theo [lộ trình](../roadmap/roadmap.md). Bắt đầu với RSS được phép rồi thêm Hacker News, GitHub Releases và dev.to. Theo các điều khoản đã rà, giữ Reddit và Product Hunt ở trạng thái tắt cho đến khi có văn bản cho phép. Báo cáo nghiên cứu không mở được điều khoản gốc của Reddit, nên cần xác nhận trực tiếp trước khi triển khai. Hỏi quản trị viên Lobsters trước khi phát hành và loại nội dung Lobsters khỏi xử lý AI trong lúc chờ phép.

## Phương án đã loại

- Dùng WatchEvent lưu trữ để tính điểm xếp hạng. Dữ liệu này thiếu sự kiện bỏ sao và không đầy đủ.
- Lấy trang GitHub Trending làm nguồn chính. Nghiên cứu không tìm thấy API ổn định được tài liệu hoá và ghi nhận giới hạn với bộ lọc thời gian.
- Thu thập ngay mọi feed có thể truy cập. Truy cập công khai chưa đủ để kết luận được phép sử dụng lại.

## Nguồn

- [Hợp đồng brainstorm nền móng](../../../plans/reports/brainstorm-261122-1931-ariadnevfeed-foundation.md)
- [Nghiên cứu nguồn dữ liệu và dịch vụ](../../../plans/reports/researcher-261122-2159-data-sources-and-services.md)
- [Phase hồ sơ quyết định](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-02-decision-records-and-roadmap.md)
