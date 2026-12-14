---
source: docs/adr/0034-host-ariadnevfeed-on-asus.md
source_sha256: 4c98ad16d1aee89af4cf74bdda200f91274a92febd75f0e611459f2077790248
---

# 0034 Chạy AriadnevFeed trên ASUS

## Trạng thái

Các quyết định về máy chủ và cơ sở dữ liệu được chấp thuận ngày 29-11-2026 (Asia/Saigon). Công việc chuẩn bị repo và chuyển production có theo dõi riêng. Thay thế các nội dung riêng cho máy HP trong [ADR 0032](0032-host-the-backend-on-the-owners-machine.md). CI do [ADR 0035](0035-run-ci-on-github-hosted-runners-in-public-repositories.md) điều chỉnh; ADR này thay thế [ADR 0033](0033-run-ci-on-self-hosted-runners.md) ngày 2026-12-13 và không còn dùng máy chủ này.

Được [ADR 0036](0036-move-the-feed-subnets-out-of-the-docker-address-pool.md) sửa đổi ngày 2026-12-14: subnet của feed chuyển từ `172.30.224.0/19` sang `10.130.224.0/19`, và feed chạy trên Docker engine gốc của hệ thống.

## Quyết định

- Máy ASUS `vchun-asus` của chủ dự án phục vụ cả phát triển và production. Máy HP đã ngừng sử dụng. Khởi tạo PostgreSQL mới để ingestion nạp lại feed. Các tài khoản, phiên và dữ liệu cũ trên HP được giữ ngoài hệ thống mới.
- Dùng bộ triển khai backend tại `deploy/host/`, Docker Compose hệ thống, project production `ariadnev-feed` và systemd user unit của `vchun`. Môi trường phát triển dùng Aspire. Triển khai production từ tag chú thích đã duyệt và có thể truy cập từ `origin/main`. Khởi tạo PostgreSQL và kiểm chứng bản sao lưu mới trước migration đầu tiên cũng như các lần sau.
- Giữ nguyên API công khai, issuer và callback OAuth. Dùng Cloudflare Tunnel đề xuất `ariadnev-feed-asus` với hostname API hiện tại. Chỉ chuyển tiếp vào API, giữ giới hạn proxy tin cậy theo connector. Dùng các subnet production và diễn tập riêng của feed trong `172.30.224.0/19`, sau khi kiểm tra route và IPAM. Listener quản trị chỉ bind loopback. Tránh publish các cổng dịch vụ Capstone đang dùng.
- Thiết lập và kiểm chứng firewall chỉ áp dụng cho nguồn lưu lượng feed trước khi công khai backend. Dùng mạng thực của ASUS để kiểm chứng chặn egress riêng tư, cho phép egress công khai cần thiết và giữ kết nối Capstone, CI. Cấu hình lưu qua reboot và thao tác hoàn tác chỉ giới hạn ở feed.
- Ngày 29-11-2026, chủ dự án chọn vault `ak` trên ASUS làm vault production. Dùng tiền tố `ARIADNEV_PROD_*`. Người vận hành có mặt để quản lý bí mật qua kênh nhập và quyền đã duyệt. Khi khởi động lại, các container đã có phục hồi mà không cần gọi vault. Việc tạo bí mật hoặc chứng chỉ cần phê duyệt riêng.
- Duy trì bản sao lưu PostgreSQL hằng đêm, kiểm tra khôi phục và bản dump trong cùng lần triển khai trước migration. Khuyến nghị mạnh bản sao mã hóa ngoài máy để tránh mất dữ liệu do hỏng một ổ đĩa. Thực hiện trước khi mở dịch vụ cho công chúng.
- Sau reboot, LUKS cần người mở khóa tại console. Sau khi mở khóa, xác minh firewall đã sẵn sàng, dịch vụ private khỏe và có dấu bật công khai trước khi phục hồi tunnel. Đo thời gian phục hồi và xác minh Capstone, CI hoạt động tốt.

## Hệ quả

Production dùng chung máy với Capstone, CI và các phiên agent. Tiến trình chạy dưới người dùng ASUS của chủ dự án có thể đọc bí mật production, nên việc tài khoản này bị xâm nhập là rủi ro production. Người dùng runner riêng của CI tiếp tục tạo ranh giới riêng. Kiểm tra CPU, RAM khả dụng, swap và đĩa trước tác vụ nặng của feed. Kiểm chứng dư địa khi các workload khác chạy. Việc mở dịch vụ cho công chúng vẫn cần IaC, kiểm tra tải và rà soát pháp lý theo ADR 0032. Hồ sơ HP tiếp tục mô tả lần triển khai đã ngừng.
