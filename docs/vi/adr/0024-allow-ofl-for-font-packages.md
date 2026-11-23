---
source: docs/adr/0024-allow-ofl-for-font-packages.md
source_sha256: da11001501fce302d71baa0e174c91dff59356acc8d9caccff7221b42f530efb
---

# 0024 Cho phép OFL-1.1 cho gói font

## Trạng thái

Đã chấp thuận ngày 2026-11-23, do trưởng dự án duyệt theo quyền chủ dự án đã ủy quyền. ADR này bổ sung cho ADR 0004 mà không sửa nó.

## Bối cảnh

Sản phẩm tự host ba họ font qua các gói Fontsource, mang giấy phép `OFL-1.1`. Tầng thư viện (ADR 0004, CORE-01) chưa liệt kê nó. Font được gửi tới trình duyệt, nên chúng là một sự phân phối thật và thuộc tầng thư viện, không phải phụ thuộc phát triển.

## Quyết định

Cho phép `OFL-1.1` trong tầng thư viện cho file font và các gói chỉ phân phối chúng. Quyết định này không mở tầng cho code dưới giấy phép OFL. `OFL-1.1` cũng được liệt kê trong tầng độc lập, vốn lặp lại mọi mã của tầng thư viện.

## Hệ quả

Danh sách cho phép không giới hạn được một giấy phép theo loại gói, nên phạm vi được giữ bằng review và bằng ghi chú trong `licences-allowed.txt`. Bộ policy dùng chung thay đổi, nên mọi repo đồng bộ lại nó và ghim hash bộ mới.

## Phương án đã loại

- Google Fonts CDN. Thêm một request bên thứ ba ở mỗi lượt truy cập và làm hỏng PWA ngoại tuyến.
- Liệt kê các gói font là phụ thuộc phát triển để dùng tầng độc lập. Cách đó che đi một sự phân phối thật.

## Nguồn

- [ADR 0004 Áp dụng hai tầng giấy phép](0004-apply-two-licence-tiers.md)
- [ADR 0018 Phân phối policy dùng chung](0018-distribute-shared-policy.md)
- [ADR 0022 Dùng stack design system cho web](0022-use-web-design-system-stack.md)
- [Luật phụ thuộc và giấy phép](../rules/dependencies-and-licences.md)
