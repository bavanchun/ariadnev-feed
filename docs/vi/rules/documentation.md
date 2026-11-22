---
source: docs/rules/documentation.md
source_sha256: 4c66ddb69147af851faf5db28a2845193c1c9585a0b360d2236b1fb18c7fcd29
---
# Luật tài liệu

Nhóm DOC. Xây trên CORE-07 (ngôn ngữ) và CORE-12 (tài liệu là một phần của "xong").

| Mã | Luật | Lý do | Cưỡng chế bằng |
|---|---|---|---|
| DOC-01 | Tài liệu nằm dưới `docs/` và được tổ chức như sau: `docs/rules/` (luật), `docs/adr/` (quyết định), `docs/roadmap/` (các giai đoạn), `docs/architecture/` (mô tả hệ thống), `docs/vi/` (bản dịch tiếng Việt). Plan và báo cáo của chúng nằm dưới `plans/`, ngoài tài liệu dài hạn. | Mỗi loại tài liệu có một nơi, không ai phải đoán. | Review; cổng tuân thủ kiểm các file bắt buộc. |
| DOC-02 | Mỗi file tiếng Anh `docs/<đường dẫn>` có bản dịch tiếng Việt ở `docs/vi/<đường dẫn>`. Hai file ở gốc repo `README.md` và `AGENTS.md` được dịch sang `docs/vi/_root/README.md` và `docs/vi/_root/AGENTS.md`. `CLAUDE.md` và `.policy/` không dịch. Mỗi bản dịch bắt đầu bằng một khối front-matter có `source` (đường dẫn bản tiếng Anh) và `source_sha256` (SHA-256 của file tiếng Anh đó). | Tiếng Anh là bản gốc; mã băm cho thấy chính xác khi nào bản dịch đã cũ. | `check-docs-parity.sh` trong job policy dùng chung và job CI `docs`. |
| DOC-03 | Viết một ADR khi một quyết định đổi ranh giới kiến trúc, chọn hoặc bỏ một công nghệ, chấp nhận một ngoại lệ giấy phép (CORE-13) hoặc chấp nhận một rủi ro còn lại. | Người đọc sau cần lý do, không chỉ kết quả. | Review. Một thay đổi có mang tính kiến trúc hay không là phán đoán. |
| DOC-04 | Giữ mỗi file tài liệu dưới 800 dòng; tách theo chủ đề khi nó dài ra. | File quá dài thôi được đọc và thôi vừa trong ngữ cảnh của agent. | Job CI `docs` ở repo workspace đếm dòng. |

## Đầu bản dịch

```text
---
source: docs/rules/00-core.md
source_sha256: <sha256 của file tiếng Anh>
---
```

Khi một file tiếng Anh đổi, hãy cập nhật bản dịch của nó, rồi làm mới `source_sha256` bằng `shasum -a 256 <file>`. Bước kiểm song ngữ báo mã băm đã cũ, bản dịch còn thiếu, và bản dịch mà nguồn tiếng Anh không còn tồn tại.

## Tác động lên tài liệu

Chỉ cập nhật tài liệu khi thay đổi chạm tới hành vi người dùng thấy, cách cài đặt, lệnh, cấu hình, kiến trúc, bảo mật, hợp đồng công khai hoặc một quyết định mà người bảo trì sẽ cần về sau. Sửa nội bộ không cần động tới tài liệu.
