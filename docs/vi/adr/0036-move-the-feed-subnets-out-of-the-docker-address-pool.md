---
source: docs/adr/0036-move-the-feed-subnets-out-of-the-docker-address-pool.md
source_sha256: 593021dc218dfef3d0a8f6735444404b3ecf17a730f6a52a7782a19dd4720294
---

# 0036 Chuyển subnet của feed ra khỏi pool địa chỉ Docker

## Trạng thái

Đã chấp thuận ngày 2026-12-14 (Asia/Saigon) theo quyết định của trưởng dự án. Sửa đổi điều khoản về subnet của [ADR 0034](0034-host-ariadnevfeed-on-asus.md); các phần còn lại của quyết định đó giữ nguyên.

## Bối cảnh

[ADR 0034](0034-host-ariadnevfeed-on-asus.md) dành dải `172.30.224.0/19` cho feed, gồm các mạng diễn tập từ `172.30.240.0/24` đến `172.30.243.0/24` và các mạng production từ `172.30.250.0/24` đến `172.30.253.0/24`.

Dải này nằm trong pool mà Docker mặc định lấy để cấp mạng. Ngày 2026-12-06, Docker engine của một dự án khác trên cùng máy (`kiri`) đã tự động cấp `172.30.0.0/16`, kèm route trên máy chủ. Dải này bao trùm cả tám subnet của feed. Quy tắc khi trùng lặp là dừng lại, nên buổi diễn tập riêng tư bị chặn.

Máy chạy nhiều hơn một Docker engine, và Docker context hiện hành đang chọn engine của dự án kia. Tường lửa của feed khớp theo tên bridge của engine tạo ra các mạng feed.

## Quyết định

- Dành dải `10.130.224.0/19` cho feed. Octet thứ ba giữ nguyên ý nghĩa: diễn tập dùng `10.130.240.0/24` đến `10.130.243.0/24`, production dùng `10.130.250.0/24` đến `10.130.253.0/24`, theo thứ tự edge, data, egress, ops. Địa chỉ host trong mỗi mạng không đổi, nên trên mạng edge connector tin cậy là `.10` và API là `.20`.
- Dải này nằm ngoài các pool địa chỉ mặc định của Docker, mạng `10.89.0.0/24` của engine `kiri`, mạng LAN và `100.64.0.0/10`.
- Chạy feed trên Docker engine gốc của hệ thống (`unix:///var/run/docker.sock`). Script trên máy chủ chỉ định rõ Docker context, host của engine và buildx builder, không dùng Docker context đang được chọn sẵn.
- Preflight kiểm tra không có route nào trên máy chủ trùng với dải đã dành riêng, và dừng nếu có.

## Hệ quả

- Việc cấp mạng mặc định của Docker không còn lấy được subnet của feed, và mạng của dự án kia giữ nguyên.
- Subnet trong Compose, địa chỉ proxy tin cậy, luật tường lửa và các kiểm thử của chúng được chuyển cùng lúc, và tường lửa được cài từ bản phát hành mang dải mới. Cho tới khi bộ triển khai backend làm xong việc này, buổi diễn tập vẫn bị chặn.
- VPN, LAN hoặc Docker engine có pool địa chỉ tuỳ chỉnh xuất hiện sau này vẫn có thể chiếm một phần dải. Bước kiểm tra route trong preflight phát hiện và dừng lại, chứ không ngăn được việc đó.
- Hồ sơ HP giữ các địa chỉ cũ, vì chúng mô tả lần triển khai đã ngừng.

## Phương án bị loại

- **Xoá hoặc chuyển mạng của dự án kia:** trong pool mặc định chỉ còn trống `172.27.0.0/16`, nên lần cấp tự động sau sẽ lại lấy `172.30.0.0/16`. Cách này còn thay đổi một dự án khác để nhường chỗ cho feed.
- **Giữ dải cũ và dựa vào route cụ thể hơn của feed:** feed sẽ hoạt động chồng lên một dải đã cấp, trái với quy tắc dừng khi trùng lặp.

## Nguồn

- [ADR 0034 Chạy AriadnevFeed trên ASUS](0034-host-ariadnevfeed-on-asus.md)
- [Kế hoạch diễn tập riêng tư](../../../plans/261129-1349-asus-production-migration/phase-02-private-rehearsal.md), ghi lại việc trùng dải quan sát ngày 2026-12-14
- Kiểm tra chỉ đọc trên máy chủ ngày 2026-12-14: Docker cho biết mạng gây trùng được tạo ngày 2026-12-06 với subnet `172.30.0.0/16`
