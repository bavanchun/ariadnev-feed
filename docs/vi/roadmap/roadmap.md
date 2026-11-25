---
source: docs/roadmap/roadmap.md
source_sha256: 95b890a5579ead0f836b151d7955f903dbd6a5c1c45de8a822c4b35ee6e5f588
---

# Lộ trình triển khai

Giai đoạn 0 dựng nền móng. Mỗi giai đoạn sau có kế hoạch triển khai riêng. Điều kiện vào cho biết khi nào có thể bắt đầu. Điều kiện xong nêu bằng chứng để kết thúc. Phải hoàn thành Giai đoạn 9 trước khi mở public.

| Giai đoạn | Phạm vi | Điều kiện vào | Điều kiện xong |
|---|---|---|---|
| 0 | Khung và bộ luật | Có thể bắt đầu ngay. | Cả bốn repo qua [cổng tuân thủ nền móng](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-07-conformance-gate-and-milestone-review.md). Chủ dự án duyệt mốc và cả bốn repo phát hành `v0.1.0` trên `main`. |
| 1A | Lát cắt backend đầu tiên và đăng nhập GitHub | Xong 0. | Một mục RSS đi qua outbox giao dịch, RabbitMQ và Ingestion vào PostgreSQL rồi xuất hiện qua REST HAL-FORMS. Xem được một trace trong Grafana. Đăng nhập GitHub qua OpenIddict hoạt động. Bật Renovate sau khi chủ dự án cài ứng dụng. |
| 1B | Prototype và design system | Xong 0. Có thể chạy song song với 1A. | So sánh hai hoặc ba prototype HTML tương tác và chốt một hướng. Design system minh hoạ kiểu chữ tiếng Việt và tiếng Anh, màu sắc, thành phần bento và chuyển động ở cả chế độ sáng lẫn tối. |
| 2 | Xếp hạng repo tăng trưởng | Xong 1A. | Phát hiện ứng viên và chụp snapshot số sao để xếp hạng theo ngày, tuần và tháng. Trang repo hiển thị lịch sử sao, SSE gửi thay đổi thứ hạng. |
| 3 | Vỏ web | Xong 1A và 1B. | Vỏ web SSR dùng BFF và hỗ trợ hai ngôn ngữ. Cài được PWA và đọc ngoại tuyến bản tin đã cache khi có bản tin. Bảng bento hỗ trợ kéo thả, đổi kích thước và lưu bố cục. Kiểm thử xuyên web và API đạt. |
| 4 | Feed tin | Xong 2. | Có tin từ Hacker News, RSS tiếng Anh và tiếng Việt được phép, GitHub Releases và dev.to, kèm nguồn và liên kết gốc. |
| 5 | Tài khoản và quản trị | Xong 3. | Người dùng lưu repo, nhập sao GitHub, quản lý bộ sưu tập và tạo API key. Khu vực quản trị kiểm quyền theo vai trò. |
| 6 | Tìm kiếm, cá nhân hoá và AI tuỳ chọn | Xong 4 và 5. | Tìm kiếm full-text và embedding hoạt động trên nội dung đã thu thập. Cá nhân hoá cần bản ghi đồng ý, có thể rút lại và xoá dữ liệu. Người dùng có thể nhập key AI cho tính năng tuỳ chọn. |
| 7 | Giao diện cho agent | Xong 5. | API public giới hạn tần suất, client MCP từ xa kết nối được, và có `llms.txt`, bản Markdown cùng WebMCP. |
| 8 | Bản tin hằng ngày và email | Xong 4. | Bản tin mỗi ngày có URL riêng theo ngày. Người đã đăng ký nhận được email và có thể huỷ đăng ký. |
| 9 | Sẵn sàng production | Trước khi mở sản phẩm cho công chúng. | Backend chạy production trên máy chủ sở hữu phía sau Cloudflare Tunnel ([ADR 0032](../adr/0032-host-the-backend-on-the-owners-machine.md)), có sao lưu và giám sát đã kiểm chứng, IaC đã duyệt được áp dụng, thử tải theo kịch bản đại diện đạt và đã rà soát với chuyên gia pháp lý. |
| Tuỳ chọn | Reddit, Product Hunt và Lobsters | Có văn bản cho phép của từng bên trước khi bắt đầu tích hợp bên đó. | Mỗi tích hợp được duyệt hoạt động trong phạm vi điều khoản bằng văn bản. Xem [ADR 0019](../adr/0019-define-product-scope-and-sources.md). |

## Trạng thái giai đoạn hiện tại

- **Giai đoạn 0**: Hoàn tất (`2026-11-23`; cả bốn repo đã phát hành `v0.1.0`).
- **Giai đoạn 1A**: Backend đã phát hành `v0.2.0` trên `main` (`2026-11-24`); còn một mục nghiệm thu mở: đồng bộ hợp đồng phía frontend (API-09) — xem [slice-evidence.md](../../../plans/261123-1302-backend-first-slice-and-github-sign-in/reports/slice-evidence.md) và [release-0.2.0.md](../../../plans/261123-1302-backend-first-slice-and-github-sign-in/reports/release-0.2.0.md).
- **Lưu trữ backend trên HP**: đang chạy trực tuyến từ 2026-11-25 (`v0.3.3`, bản phát hành đầu `v0.3.0`, [ADR 0032](../adr/0032-host-the-backend-on-the-owners-machine.md), [hosting-evidence.md](../../../plans/261124-1030-host-backend-on-hp-behind-cloudflare-tunnel/reports/hosting-evidence.md)); các cổng mở công chúng Giai đoạn 9 (IaC đã duyệt, kịch bản thử tải, rà soát pháp lý) vẫn mở.

## Lớp kiểm thử theo giai đoạn

| Bắt đầu từ | Lớp kiểm thử | Nội dung kiểm chứng |
|---|---|---|
| 0 | Đơn vị | Hành vi ứng dụng và điều phối handler trong phạm vi cô lập. |
| 0 | Tích hợp | Thành phần backend hoạt động với dịch vụ thật, gồm luồng outbox và inbox. |
| 0 | Kiến trúc | Ranh giới phụ thuộc giữa các project và module được giữ. |
| 0 | Hợp đồng | OpenAPI và client frontend đã sinh khớp nhau, có phát hiện thay đổi phá vỡ. |
| 0 | E2E khói | Trình duyệt tải trang trạng thái của bản build và đổi được ngôn ngữ. |
| 0 | Tải khói | Kịch bản k6 chạy trên khung đạt ngưỡng ở cổng phát hành. |
| 3 | E2E xuyên web và API | Ứng dụng web đã render hoàn thành một luồng qua BFF và API backend. |
| 9 | Tải gần production | Kịch bản lưu lượng thực tế đạt các ngưỡng đã định với dịch vụ gần môi trường production. |

Dùng [số liệu chi phí và hạn mức](cost-and-limits.md) khi tính quy mô cho xếp hạng, tìm kiếm và production.
