---
source: docs/README.md
source_sha256: c5f2a437708f9c498bae1fffe7f79693ffc6006af88041d9f9e550763e375e30
---

# Tài liệu AriadnevFeed

- [Luật cốt lõi](rules/00-core.md) áp dụng cho cả bốn kho mã. [Ma trận cưỡng chế](rules/enforcement-matrix.md) cho biết mỗi luật được thực thi bằng phép kiểm tra hay bước review nào.
- [Luật theo chủ đề](rules/) bao gồm Git và CI, phát triển backend và frontend, hợp đồng API, dữ liệu và thông điệp, kiểm thử, bảo mật, quan sát hệ thống, phụ thuộc, tài liệu và quy trình của agent.
- [Tổng quan kiến trúc](architecture/overview.md) mô tả các ranh giới hệ thống và cách các kho phối hợp. [Hồ sơ quyết định](adr/) giải thích vì sao dự án chọn các ranh giới đó.
- [Quyết định về CI runner](adr/0035-run-ci-on-github-hosted-runners-in-public-repositories.md) ghi lại lý do CI chạy trên runner `ubuntu-24.04` do GitHub host trong các repo công khai.
- Xem [quyết định lưu trữ trên ASUS](adr/0034-host-ariadnevfeed-on-asus.md) về việc chuyển từ máy HP. [Quyết định về subnet của feed](adr/0036-move-the-feed-subnets-out-of-the-docker-address-pool.md) sửa đổi dải địa chỉ trong đó.
- [Lộ trình](roadmap/roadmap.md) liệt kê các giai đoạn thực hiện. [Chi phí và giới hạn](roadmap/cost-and-limits.md) ghi lại nghiên cứu dùng để xếp thứ tự các giai đoạn.
- [README của workspace](_root/README.md) hướng dẫn thiết lập và kiểm tra tuân thủ. [Kế hoạch](../../plans/) ghi phạm vi và trạng thái của từng thay đổi.

Tài liệu tiếng Anh là bản gốc. [Đọc mục lục bằng tiếng Anh](../README.md).
