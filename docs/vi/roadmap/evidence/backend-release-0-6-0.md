---
source: docs/roadmap/evidence/backend-release-0-6-0.md
source_sha256: 8f0f7cab9983f873ed83dcef7df2677cdb1d83ef8eb54bff76252cbbc0f65ddb
---

# Báo cáo phát hành: `v0.6.0` (`bavanchun/ariadnev-feed-backend`)

- **Ngày:** 2026-12-15 (Asia/Saigon)
- **Tag:** `v0.6.0` (SHA tag có chú thích `c20ed520a66fdd60ef03237eb6a2d67fb2ea12f1`, trỏ tới `d826b42a2db796cc71b1ca6dad32371c8ecf8125`)
- **PR phát hành:** [#88](https://github.com/bavanchun/ariadnev-feed-backend/pull/88) (`release/0.6.0 -> main`, merge commit `d826b42a2db796cc71b1ca6dad32371c8ecf8125`)
- **Head của nhánh phát hành:** `a913409` (changelog do git-cliff 2.14.2 tạo)
- **PR merge ngược:** [#89](https://github.com/bavanchun/ariadnev-feed-backend/pull/89) (`main -> develop`, merge commit `786511fa148e2ec39de1e39f4c48ae6e0012300c`)
- **Trạng thái mã nguồn:** `cc7b311` (head của `develop` lúc cắt bản phát hành)

## Thay đổi được đưa vào kể từ `v0.5.0`

Mục `v0.6.0` trong [`CHANGELOG.md`](https://github.com/bavanchun/ariadnev-feed-backend/blob/v0.6.0/CHANGELOG.md) của backend là danh sách chính thức.

### Tính năng
- [#86](https://github.com/bavanchun/ariadnev-feed-backend/pull/86) Phục vụ bảng xếp hạng, repository và lịch sử sao qua API
- [#87](https://github.com/bavanchun/ariadnev-feed-backend/pull/87) Phát luồng các lần công bố bảng xếp hạng qua server-sent events

## Ảnh hưởng đáng chú ý

- Tài nguyên `/v1` mới: `GET /v1/rankings/{period}`, `GET /v1/repositories/{owner}/{name}` cùng lịch sử sao của nó, và luồng `GET /v1/rankings/events` ([kiến trúc](../../architecture/overview.md#luồng-đọc-bảng-xếp-hạng)). Resource gốc thêm `rankings`, `repositories` và `liveUpdates`. `oasdiff breaking` 1.39.0 không thấy thay đổi phá vỡ nào.
- Không có migration: cả hai thay đổi đều đọc schema `repositories` có sẵn.
- Host API đọc các lần công bố mới nhất mỗi 15 giây; `Repositories:Live` đặt các khoảng thời gian của luồng và giới hạn 1.000 luồng mỗi instance.

## Bằng chứng cổng kiểm tra và tuân thủ

- **CI khi push `develop` lúc cắt bản phát hành (`cc7b311`):** lượt chạy [`49549920627`](https://github.com/bavanchun/ariadnev-feed-backend/actions/runs/49549920627), thành công.
- **CI của PR phát hành:** lượt chạy [`49573572552`](https://github.com/bavanchun/ariadnev-feed-backend/actions/runs/49573572552), thành công.
- **CI khi push `main` tại `d826b42`:** lượt chạy [`49574753470`](https://github.com/bavanchun/ariadnev-feed-backend/actions/runs/49574753470), thành công.
- **CI khi push `develop` sau khi merge ngược (`786511f`):** lượt chạy [`49575932651`](https://github.com/bavanchun/ariadnev-feed-backend/actions/runs/49575932651), thành công.
- **Kiểm thử tải nhanh (`load/smoke.js`, k6 2.4.0, TEST-04):** ngày 2026-12-15 trên AppHost cục bộ với `--github-stand-in --seed-repositories` tại `cc7b311`. Kiểm tra đạt 14.036 trên 14.036, `http_req_failed` 0%, p95 tổng 28,61 ms; bảng xếp hạng 40,07 ms, repository 24,31 ms, lịch sử sao 12,14 ms (ngưỡng 100 ms). Stand-in theo dõi 40 repository, nên một trang xếp hạng có ít hơn 100 dòng.
- **Luồng sự kiện:** k6 không có client server-sent events, nên tải của luồng được kiểm bằng các integration test về giới hạn kết nối, channel có giới hạn và pool kết nối. Một lệnh `curl -N` cục bộ nhận `200 text/event-stream`, `Cache-Control: no-store`, `retry: 10000` kèm `id` mới nhất, và một comment `: keep-alive` trong vòng 20 giây.
- **Tuân thủ liên repo (`bash scripts/check-conformance.sh`):** thoát với mã `1`. Mọi kiểm tra đều `PASS` hoặc `N/A` trừ API-09 của backend và frontend: bản OpenAPI của frontend có trước #86 và #87. Theo thứ tự của API-09, frontend đồng bộ sau thay đổi của backend, trong phase nguồn dữ liệu frontend của kế hoạch Giai đoạn 2. Checkout: workspace `957f776`, backend `a913409`, frontend `ab36651`, infra `c5e0c47`.
- **Sự đồng ý của chủ dự án (CORE-05):** đưa ra khoảng 22:30 +07 ngày 2026-12-15 và được dán vào [#88](https://github.com/bavanchun/ariadnev-feed-backend/pull/88). Chủ dự án viết: "Release ngay bản backend v0.6.0 (smoke test, nhánh release kèm changelog, gắn tag). Chưa deploy. Trước khi merge vào main thì hỏi tôi." Khi được hỏi có merge vào `main`, gắn tag `v0.6.0` và merge ngược mà chưa triển khai hay không, chủ dự án chọn nguyên văn: "Đồng ý merge v0.6.0 (Recommended)".

## Giới hạn đã biết

- Bản phát hành chưa được triển khai, theo yêu cầu của chủ dự án; `v0.5.0` cũng chưa triển khai, còn chờ `GITHUB_API_TOKEN` và máy chủ ASUS.
- Khi triển khai: sao lưu PostgreSQL trước (DATA-04), rồi kiểm tra `GET /v1` qua hostname công khai và giữ `curl -N -H 'Accept: text/event-stream'` trên luồng qua Cloudflare hơn 150 giây, thấy được heartbeat.
- Trang xếp hạng 100 dòng chưa được đo dưới tải; việc này chờ dữ liệu sau khi triển khai.
