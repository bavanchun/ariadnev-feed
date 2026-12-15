---
source: docs/roadmap/roadmap.md
source_sha256: ab7f7bb02ee2d73e3327cd1f0b305bb8822cc85bb7d864409d377114b1cee7b0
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
| 9 | Sẵn sàng production | Trước khi mở sản phẩm cho công chúng. | Backend dự kiến chạy production trên máy chủ sở hữu phía sau Cloudflare Tunnel ([ADR 0034](../adr/0034-host-ariadnevfeed-on-asus.md)), có sao lưu và giám sát đã kiểm chứng, IaC đã duyệt được áp dụng, thử tải theo kịch bản đại diện đạt và đã rà soát với chuyên gia pháp lý. |
| Tuỳ chọn | Reddit, Product Hunt và Lobsters | Có văn bản cho phép của từng bên trước khi bắt đầu tích hợp bên đó. | Mỗi tích hợp được duyệt hoạt động trong phạm vi điều khoản bằng văn bản. Xem [ADR 0019](../adr/0019-define-product-scope-and-sources.md). |

## Trạng thái giai đoạn hiện tại

- **Giai đoạn 0**: Hoàn tất (`2026-11-23`; cả bốn repo đã phát hành `v0.1.0`).
- **Giai đoạn 1A**: Hoàn thành (`2026-12-13`). Backend đã phát hành `v0.2.0` trên `main` ngày `2026-11-24`. Việc đồng bộ hợp đồng phía frontend (API-09) đã vào frontend qua [#53](https://github.com/bavanchun/ariadnev-feed-frontend/pull/53) ngày `2026-11-25`, và cổng tuân thủ báo API-09 đạt ở cả hai repo ngày `2026-12-13`. Bằng chứng: [slice-evidence.md](evidence/backend-first-slice-evidence.md) và [release-0.2.0.md](evidence/backend-release-0-2-0.md).
- **Giai đoạn 1B**: Design system đã có trong frontend, dựng từ prototype Depth v2 được chọn; giai đoạn chưa đóng (trạng thái ngày `2026-12-14`): còn chờ lần đăng nhập thật của chủ dự án ([#73](https://github.com/bavanchun/ariadnev-feed-frontend/issues/73)) và việc duyệt đóng giai đoạn. Kế hoạch: [close-stages-1a-to-3](../../../plans/261213-0712-close-stages-1a-to-3/plan.md). Bằng chứng: prototype ([#23](https://github.com/bavanchun/ariadnev-feed-frontend/pull/23)), token, font tự lưu trữ có subset tiếng Việt, giao diện sáng và tối cùng cài đặt chuyển động ([#26](https://github.com/bavanchun/ariadnev-feed-frontend/pull/26)), trang kit sống và các phép so sánh với prototype ([#27](https://github.com/bavanchun/ariadnev-feed-frontend/pull/27)), component và biểu đồ ([#29](https://github.com/bavanchun/ariadnev-feed-frontend/pull/29), [#30](https://github.com/bavanchun/ariadnev-feed-frontend/pull/30), [#31](https://github.com/bavanchun/ariadnev-feed-frontend/pull/31), [#36](https://github.com/bavanchun/ariadnev-feed-frontend/pull/36)) và bảng bento ([#46](https://github.com/bavanchun/ariadnev-feed-frontend/pull/46)).
- **Khung web Giai đoạn 3**: Frontend `v0.2.1` đã phát hành trên `main` ngày `2026-12-14` qua [#99](https://github.com/bavanchun/ariadnev-feed-frontend/pull/99) (tag `v0.2.1`) và đã merge ngược về `develop` qua [#101](https://github.com/bavanchun/ariadnev-feed-frontend/pull/101). Giai đoạn 1B và 3 vẫn **chưa đóng** (trạng thái ngày `2026-12-14`): việc duy nhất còn lại là lần đăng nhập GitHub thật của chủ dự án qua ứng dụng web ([#73](https://github.com/bavanchun/ariadnev-feed-frontend/issues/73)), sau đó việc đóng giai đoạn mới được rà soát và duyệt. Ứng dụng web chưa được triển khai production. Kế hoạch: [close-stages-1a-to-3](../../../plans/261213-0712-close-stages-1a-to-3/plan.md). Bằng chứng: [web-shell-evidence.md](evidence/web-shell-evidence.md).
  - Render phía máy chủ qua BFF bằng tiếng Việt và tiếng Anh: [#28](https://github.com/bavanchun/ariadnev-feed-frontend/pull/28), [#39](https://github.com/bavanchun/ariadnev-feed-frontend/pull/39), [#61](https://github.com/bavanchun/ariadnev-feed-frontend/pull/61), [#62](https://github.com/bavanchun/ariadnev-feed-frontend/pull/62). Bản sửa chuyển ngôn ngữ ở [#61](https://github.com/bavanchun/ariadnev-feed-frontend/pull/61) chỉ mới được đo trên Chromium.
  - Ứng dụng cài đặt được, có trang ngoại tuyến: [#50](https://github.com/bavanchun/ariadnev-feed-frontend/pull/50). Chưa route bản tin nào đánh dấu trang của mình là được cache, nên bài kiểm bản tin ngoại tuyến tự cấp header phản hồi đó.
  - Bảng bento kéo thả, đổi kích thước và lưu bố cục: [#46](https://github.com/bavanchun/ariadnev-feed-frontend/pull/46). Bố cục chỉ được lưu trên thiết bị.
  - Luồng từ web tới API qua BFF: [#62](https://github.com/bavanchun/ariadnev-feed-frontend/pull/62), [#64](https://github.com/bavanchun/ariadnev-feed-frontend/pull/64). Luồng chạy local với đăng nhập phát triển của backend (kết quả ở [#64](https://github.com/bavanchun/ariadnev-feed-frontend/pull/64)); CI không có backend nên không chạy.
  - **Đang chờ**: lần đăng nhập GitHub thật duy nhất của chủ dự án qua ứng dụng web chưa được ghi nhận ([#73](https://github.com/bavanchun/ariadnev-feed-frontend/issues/73)). Việc rà soát và duyệt đóng giai đoạn diễn ra sau đó.
  - Các giới hạn đã biết, liệt kê trong [bằng chứng](evidence/web-shell-evidence.md#các-ngoại-lệ-đang-áp-dụng): khung admin ([#83](https://github.com/bavanchun/ariadnev-feed-frontend/issues/83)), lượt tải đầu của `/` ([#72](https://github.com/bavanchun/ariadnev-feed-frontend/issues/72)) và bài kiểm E2E cho 404 được hoãn ([#63](https://github.com/bavanchun/ariadnev-feed-frontend/issues/63)).
- **Giai đoạn 2**: Đang thực hiện (trạng thái ngày `2026-12-15`). Backend `v0.5.0` đã phát hành ngày `2026-12-15` ([bằng chứng phát hành](evidence/backend-release-0-5-0.md)): khám phá repository ứng viên, chụp số sao mỗi ngày và bảng xếp hạng ngày, tuần, tháng, không thay đổi API. Backend `v0.6.0` tiếp nối ngày `2026-12-15` ([bằng chứng phát hành](evidence/backend-release-0-6-0.md)): API bảng xếp hạng, repository và lịch sử sao, cùng luồng sự kiện bảng xếp hạng. Cả hai bản đều chưa được triển khai nên việc thu thập dữ liệu chưa bắt đầu: còn chờ token GitHub và máy chủ ASUS. Tiếp theo là các trang frontend. Kế hoạch là [repository-growth-rankings](../../../plans/261214-2002-repository-growth-rankings/plan.md).
- **Chuyển máy chủ backend**. HP chạy backend từ ngày 25-11-2026. [Hồ sơ triển khai HP](evidence/hp-hosting-evidence.md) được giữ để tham khảo. ASUS là đích chuyển đã duyệt theo [ADR 0034](../adr/0034-host-ariadnevfeed-on-asus.md). Backend `v0.4.0`, mang theo gói máy chủ cho ASUS, đã phát hành ngày `2026-12-14` và chưa được triển khai ([bằng chứng phát hành](evidence/backend-release-0-4-0.md)).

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
