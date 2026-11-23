---
source: docs/adr/0028-allow-0bsd-for-runtime-packages.md
source_sha256: b51685b1bc07e4523e0ca73f9f230bb493888e72a952280a84277521b8ced8cc
---

# 0028 Cho phép 0BSD cho gói runtime

## Trạng thái

Đã chấp thuận ngày 2026-11-23, do trưởng dự án duyệt theo quyền chủ dự án đã ủy quyền. ADR này bổ sung cho ADR 0004 mà không sửa nó.

Dòng quyết định: "Approved by the project lead under the owner's delegated authority, 2026-11-23: allow 0BSD in both licence tiers."

## Bối cảnh

Motion (ADR 0022) và `framer-motion` phụ thuộc vào `tslib`, thư viện hàm hỗ trợ runtime của TypeScript, mang giấy phép `0BSD`. Tầng thư viện (ADR 0004, CORE-01) chưa liệt kê nó, nên bước kiểm giấy phép gói của frontend bị lỗi. `tslib` được gửi tới trình duyệt, nên nó là một sự phân phối thật và thuộc tầng thư viện. `0BSD` được OSI công nhận và dễ dãi hơn MIT: không đòi ghi công. Nó đã có sẵn trong công cụ phát triển, vốn thuộc tầng độc lập.

## Quyết định

Cho phép `0BSD` trong tầng thư viện và tầng độc lập, vốn lặp lại mọi mã của tầng thư viện.

## Hệ quả

Giấy phép này dễ dãi, nên không có quy tắc review nào đổi. Bộ policy dùng chung thay đổi, nên mọi repo đồng bộ lại nó và ghim hash bộ mới.

## Phương án đã loại

- Ngoại lệ theo gói cho `tslib`. Danh sách cho phép không giới hạn được một giấy phép theo gói, như ADR 0024 đã nêu.
- Bỏ Motion. Sẽ mất layout animation và cử chỉ mà motion spec cần.

## Nguồn

- [ADR 0004 Áp dụng hai tầng giấy phép](0004-apply-two-licence-tiers.md)
- [ADR 0018 Phân phối policy dùng chung](0018-distribute-shared-policy.md)
- [ADR 0022 Dùng stack design system cho web](0022-use-web-design-system-stack.md)
- [ADR 0024 Cho phép OFL-1.1 cho gói font](0024-allow-ofl-for-font-packages.md)
- [Luật phụ thuộc và giấy phép](../rules/dependencies-and-licences.md)
