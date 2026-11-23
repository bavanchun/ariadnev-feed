---
source: docs/rules/backend-architecture.md
source_sha256: d62366c6c07ffe25351cc7c5fb355d73ca0e59b2b9474a80b5c1204ae8817af5
---
# Luật kiến trúc backend

Nhóm BE. Áp dụng cho repo `backend` (.NET 10 LTS).

| Mã | Luật | Lý do | Cưỡng chế bằng |
|---|---|---|---|
| BE-01 | Phụ thuộc chỉ đi một chiều: Domain <- Application <- Infrastructure <- host. Domain không tham chiếu project nào khác và không tham chiếu gói hạ tầng nào. | Quy tắc nghiệp vụ dễ test và không dính chi tiết framework. | Project test kiến trúc. |
| BE-02 | Hai host, `Api` và `Ingestion`, dùng chung ba tầng. Code trong mỗi tầng chia theo thư mục module. Mỗi host chỉ nạp các module mình cần, và module không với vào phần nội bộ của module khác. Hai host không tham chiếu lẫn nhau; chúng nói chuyện qua gRPC và RabbitMQ. | Một bộ tầng giữ solution gọn; thư mục module giữ cho việc tách dịch vụ sau này rẻ. | Project test kiến trúc; review ranh giới module. |
| BE-03 | Dispatcher cho command và query, outbox và consumer tin nhắn được viết ngay trong repo này dưới dạng các lớp mỏng. Không dùng các framework mediator, messaging và ánh xạ nằm trong danh sách cấm gói. | Các thư viện đó đã chuyển sang điều khoản thương mại (CORE-01), còn lớp mỏng thì đủ nhỏ để tự giữ và đọc được. | Kiểm tên gói trong job CI `licences`; review. |
| BE-04 | Kiểu sinh từ file `.proto` không vào Domain và Application. Chúng được ánh xạ ở rìa Infrastructure và host. | Định dạng truyền tải không được rò vào code nghiệp vụ. | Project test kiến trúc. |
| BE-05 | Nullable reference type bật và cảnh báo là lỗi ở mọi project. | Trình biên dịch tự tìm cả một lớp lỗi null miễn phí. | `Directory.Build.props`; build không cảnh báo ở job CI `build`. |
| BE-06 | AppHost của Aspire đăng ký project bằng `AddDotnetProject` và khởi động Postgres, Valkey, RabbitMQ, container Grafana LGTM và cả hai host. Một lệnh dựng được toàn bộ môi trường local. | Người mới có hệ thống chạy được mà không cần danh sách việc phải làm. | Build AppHost ở job CI `build`; chạy local kiểm bằng review. |
