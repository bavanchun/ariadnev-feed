---
source: docs/roadmap/evidence/backend-release-0-4-0.md
source_sha256: c43c1ddfaf2d5549e92a03a8f8226e766377da991d6c6541355b31ce49c93e5f
---

# Báo cáo phát hành: `v0.4.0` (`bavanchun/ariadnev-feed-backend`)

- **Ngày:** 2026-12-14 (Asia/Saigon)
- **Tag:** `v0.4.0` (SHA tag có chú thích `377824b214c8e626904c0694b3053674ec690fa0`, trỏ tới `2fb2c046a7221862569c3a16c595614a9c1121c6`)
- **PR phát hành:** [#76](https://github.com/bavanchun/ariadnev-feed-backend/pull/76) (`release/0.4.0 -> main`, merge commit `2fb2c046a7221862569c3a16c595614a9c1121c6`)
- **Head của nhánh phát hành:** `39d03b02328b3a34f96add0e9e4ad15d4feba898`
- **PR merge ngược:** [#77](https://github.com/bavanchun/ariadnev-feed-backend/pull/77) (`main -> develop`, merge commit `fbf191eb844c03be54c2472692742a19aa48b1ca`)
- **Trạng thái mã nguồn:** `f0f9e41ce09db1d9899bdad4dbb3ba35ab089cf9` (head của `develop` lúc cắt bản phát hành)

## Thay đổi được đưa vào kể từ `v0.3.3`

Mục `v0.4.0` trong [`CHANGELOG.md`](https://github.com/bavanchun/ariadnev-feed-backend/blob/v0.4.0/CHANGELOG.md) của backend là danh sách chính thức.

### Tính năng
- [#56](https://github.com/bavanchun/ariadnev-feed-backend/pull/56) Thêm tuỳ chọn nạp feed phát triển cho stand-in
- [#68](https://github.com/bavanchun/ariadnev-feed-backend/pull/68) Trả về các vai trò của tài khoản trong phản hồi người dùng hiện tại
- [#71](https://github.com/bavanchun/ariadnev-feed-backend/pull/71) Cung cấp tài khoản admin phát triển trong GitHub stand-in

### Sửa lỗi
- [#57](https://github.com/bavanchun/ariadnev-feed-backend/pull/57) Tôn trọng môi trường của launch profile cho lớp chặn stand-in
- [#63](https://github.com/bavanchun/ariadnev-feed-backend/pull/63) Giới hạn tệp secret của máy chủ trong tmpfs
- [#66](https://github.com/bavanchun/ariadnev-feed-backend/pull/66) Nâng các gói ASP.NET Core và EF Core lên 10.0.16 do cảnh báo bảo mật
- [#70](https://github.com/bavanchun/ariadnev-feed-backend/pull/70) Chỉ đếm mục read-model sau khi transaction inbox đã commit
- [#72](https://github.com/bavanchun/ariadnev-feed-backend/pull/72) Nâng ảnh runtime .NET lên 10.0.16 và pin SDK lên 10.0.405
- [#73](https://github.com/bavanchun/ariadnev-feed-backend/pull/73) Pin các script máy chủ vào Docker engine gốc của hệ điều hành
- [#74](https://github.com/bavanchun/ariadnev-feed-backend/pull/74) Chuyển subnet của feed sang `10.130.224.0/19` ([ADR 0036](../../adr/0036-move-the-feed-subnets-out-of-the-docker-address-pool.md))

### Tài liệu
- [#54](https://github.com/bavanchun/ariadnev-feed-backend/pull/54) Ghi lại cấu hình tunnel và đăng nhập production
- [#75](https://github.com/bavanchun/ariadnev-feed-backend/pull/75) Chạy preflight trước lượt diễn tập

### Bảo trì
- [#55](https://github.com/bavanchun/ariadnev-feed-backend/pull/55) Tách nhãn CI runner thành nhẹ và nặng
- [#58](https://github.com/bavanchun/ariadnev-feed-backend/pull/58) Chuẩn bị gói máy chủ backend cho ASUS (`deploy/host/`)
- [#62](https://github.com/bavanchun/ariadnev-feed-backend/pull/62) Thêm tường lửa ASUS giới hạn cho feed
- [#59](https://github.com/bavanchun/ariadnev-feed-backend/pull/59), [#60](https://github.com/bavanchun/ariadnev-feed-backend/pull/60), [#61](https://github.com/bavanchun/ariadnev-feed-backend/pull/61), [#64](https://github.com/bavanchun/ariadnev-feed-backend/pull/64), [#65](https://github.com/bavanchun/ariadnev-feed-backend/pull/65) Cập nhật phụ thuộc do Renovate đề xuất

## Ảnh hưởng đáng chú ý

- `deploy/host/` thay thế `deploy/hp/`.
- `/v1/me` có thêm `roles`, để trống với thành viên không có vai trò.
- Không có tệp migration nào thay đổi kể từ `v0.3.3`.

## Bằng chứng cổng kiểm tra và tuân thủ

- **CI khi push `develop` lúc cắt bản phát hành:** lượt chạy [`49248948740`](https://github.com/bavanchun/ariadnev-feed-backend/actions/runs/49248948740), thành công.
- **CI của PR phát hành:** lượt chạy [`49250638469`](https://github.com/bavanchun/ariadnev-feed-backend/actions/runs/49250638469), thành công.
- **CI khi push `main` tại `2fb2c04`:** lượt chạy [`49290271326`](https://github.com/bavanchun/ariadnev-feed-backend/actions/runs/49290271326), thành công.
- **CI khi push `develop` sau khi merge ngược (`fbf191e`):** lượt chạy [`49291609820`](https://github.com/bavanchun/ariadnev-feed-backend/actions/runs/49291609820), thành công.
- **Tuân thủ liên repo (`bash scripts/check-conformance.sh`), theo ghi nhận trong [#76](https://github.com/bavanchun/ariadnev-feed-backend/pull/76):** thoát với mã `0`, mọi kiểm tra đều `PASS` hoặc `N/A`. Checkout: workspace `a3850dd`, backend `f0f9e41`, frontend `acd3ced`, infra `c5e0c47`.
- **Sự đồng ý của chủ dự án (CORE-05):** đưa ra lúc 2026-12-14 16:13 +07 và được dán vào [#76](https://github.com/bavanchun/ariadnev-feed-backend/pull/76), nguyên văn: "Đồng ý merge backend release/0.4.0 vào main, gắn tag v0.4.0, merge main về develop; API công khai vẫn 530 cho đến cutover ASUS, #73 vẫn để sau."

## Giới hạn đã biết

- Bản phát hành chưa được triển khai. `https://feed-api.ariadnev.com/v1` trả về HTTP `530` ngày 2026-12-14 và còn ngừng cho đến khi cutover sang ASUS.
- Chưa có ảnh nào được build trên ASUS, nên chưa ghi nhận image ID.
- Việc kiểm tra đăng nhập GitHub thật qua ứng dụng web vẫn đang chờ ([frontend #73](https://github.com/bavanchun/ariadnev-feed-frontend/issues/73)).
