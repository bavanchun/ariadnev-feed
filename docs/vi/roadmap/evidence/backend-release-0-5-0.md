---
source: docs/roadmap/evidence/backend-release-0-5-0.md
source_sha256: 6c757c452e6c99240c3edea49b1424b9124095a097c2648dac5f4e16691bf115
---

# Báo cáo phát hành: `v0.5.0` (`bavanchun/ariadnev-feed-backend`)

- **Ngày:** 2026-12-15 (Asia/Saigon)
- **Tag:** `v0.5.0` (SHA tag có chú thích `25391d2e490d3301b7de6b60fdd37d6249712258`, trỏ tới `84b5d029f6979e722b593319a78eb630431e58a3`)
- **PR phát hành:** [#84](https://github.com/bavanchun/ariadnev-feed-backend/pull/84) (`release/0.5.0 -> main`, merge commit `84b5d029f6979e722b593319a78eb630431e58a3`)
- **Head của nhánh phát hành:** `9b0a0df` (changelog do git-cliff 2.14.2 tạo)
- **PR merge ngược:** [#85](https://github.com/bavanchun/ariadnev-feed-backend/pull/85) (`main -> develop`, merge commit `28aecf7f3e76432e513b01fa4924f05ea8bf62bc`)
- **Trạng thái mã nguồn:** `0e0c1440c9b5780af228337d15dfe4d8488f3855` (head của `develop` lúc cắt bản phát hành)

## Thay đổi được đưa vào kể từ `v0.4.0`

Mục `v0.5.0` trong [`CHANGELOG.md`](https://github.com/bavanchun/ariadnev-feed-backend/blob/v0.5.0/CHANGELOG.md) của backend là danh sách chính thức.

### Tính năng
- [#78](https://github.com/bavanchun/ariadnev-feed-backend/pull/78) Thêm module repositories và nơi lưu snapshot
- [#80](https://github.com/bavanchun/ariadnev-feed-backend/pull/80) Thêm client GitHub, cách xử lý token và stand-in phát triển
- [#81](https://github.com/bavanchun/ariadnev-feed-backend/pull/81) Khám phá repository và chụp số sao mỗi ngày
- [#83](https://github.com/bavanchun/ariadnev-feed-backend/pull/83) Tính và công bố bảng xếp hạng tăng sao hằng ngày

### Sửa lỗi
- [#79](https://github.com/bavanchun/ariadnev-feed-backend/pull/79) Đếm và khôi phục schema repositories
- [#82](https://github.com/bavanchun/ariadnev-feed-backend/pull/82) Thu thập lại repository đang tạm dừng khi chúng tăng sao trở lại và giữ việc loại trừ qua các lần đổi tên

## Ảnh hưởng đáng chú ý

- Schema `repositories` mới cùng các migration. Host Ingestion khám phá repository ứng viên, chụp số sao mỗi ngày một lần và công bố bảng xếp hạng ngày, tuần và tháng ([ADR 0037](../../adr/0037-collect-star-snapshots-and-rank-repositories.md)).
- Host Ingestion cần `GITHUB_API_TOKEN` để thu thập. `Repositories__Collection__Enabled=false` tắt mọi job thu thập.
- Không thay đổi API: `/v1` phục vụ cùng các tài nguyên như `v0.4.0`.

## Bằng chứng cổng kiểm tra và tuân thủ

- **CI khi push `develop` lúc cắt bản phát hành (`0e0c144`):** lượt chạy [`49401702913`](https://github.com/bavanchun/ariadnev-feed-backend/actions/runs/49401702913), thành công.
- **CI của PR phát hành:** lượt chạy [`49403537974`](https://github.com/bavanchun/ariadnev-feed-backend/actions/runs/49403537974), thành công.
- **CI khi push `main` tại `84b5d02`:** lượt chạy [`49405103683`](https://github.com/bavanchun/ariadnev-feed-backend/actions/runs/49405103683), thành công.
- **CI khi push `develop` sau khi merge ngược (`28aecf7`):** lượt chạy [`49406191411`](https://github.com/bavanchun/ariadnev-feed-backend/actions/runs/49406191411), thành công.
- **Kiểm thử tải nhanh (`load/smoke.js`, k6 2.4.0, TEST-04):** ngày 2026-12-15 trên AppHost cục bộ với `--github-stand-in --seed-repositories`, nên các job thu thập và xếp hạng chạy trong lúc kiểm thử. Kiểm tra đạt 7.252 trên 7.252, `http_req_failed` 0%, p95 9,62 ms (ngưỡng 100 ms). Bảng xếp hạng ngày, tuần và tháng được công bố cho hai ngày, mỗi bảng có 38 repository đủ điều kiện.
- **Tuân thủ liên repo (`bash scripts/check-conformance.sh`), theo ghi nhận trong [#84](https://github.com/bavanchun/ariadnev-feed-backend/pull/84):** thoát với mã `0`, mọi kiểm tra đều `PASS` hoặc `N/A`. Checkout: workspace `a7d4990`, backend `9b0a0df`, frontend `acd3ced`, infra `c5e0c47`.
- **Sự đồng ý của chủ dự án (CORE-05):** đưa ra khoảng 04:52 +07 ngày 2026-12-15 và được dán vào [#84](https://github.com/bavanchun/ariadnev-feed-backend/pull/84). Khi được hỏi "Should I cut backend v0.5.0 now?", chủ dự án chọn nguyên văn: "Release now (Recommended)".

## Giới hạn đã biết

- Bản phát hành chưa được triển khai. Ngày 2026-12-15 chủ dự án trả lời "Not yet": token của tài khoản máy GitHub và máy chủ ASUS chưa sẵn sàng. Mốc 30 ngày dữ liệu cho bảng xếp hạng tháng bắt đầu từ lượt quét đầu tiên sau khi triển khai, không phải từ tag này.
- Khi triển khai: sao lưu PostgreSQL trước migration (DATA-04), cấp `GITHUB_API_TOKEN` qua script secrets, rồi kiểm tra các dòng `job_runs` của ngày hôm sau, `sweep_coverage` và dòng `ranking_publications` đầu tiên.
- Chưa có lệnh gọi GitHub API thật nào; việc thu thập mới được chạy trên stand-in.
