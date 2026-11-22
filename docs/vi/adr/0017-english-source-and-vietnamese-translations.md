---
source: docs/adr/0017-english-source-and-vietnamese-translations.md
source_sha256: 2329bef37694c5eab3c56a87a52fd676ffa90c5aeada36cf9240a3f297ccfe32
---

# 0017 Dùng bản gốc tiếng Anh và bản dịch tiếng Việt

## Trạng thái

Đã chấp thuận ngày 2026-11-22.

## Bối cảnh

Cả hai nhóm độc giả cần tài liệu dự án được duy trì. Khi hai bản lệch nhau, người đóng góp cần biết bản nào có hiệu lực và bản dịch đã theo kịp hay chưa.

## Quyết định

Lưu bản gốc tiếng Anh trong `docs/` và bản tiếng Việt tại cùng đường dẫn tương đối dưới `docs/vi/`. Với `README.md` và `AGENTS.md` ở gốc repo, dùng `docs/vi/_root/`. Phần YAML front matter đầu bản dịch ghi `source` là đường dẫn tính từ gốc repo và `source_sha256` là SHA-256 của toàn bộ tệp tiếng Anh. Bản tiếng Anh có hiệu lực khi hai bản khác nhau.

## Hệ quả

Cập nhật bản dịch và tính lại mã băm sau khi rà thay đổi bản tiếng Anh. Kiểm tra song ngữ phát hiện bản dịch còn thiếu hoặc mã băm không khớp nội dung tệp nguồn. Độ chính xác của bản dịch vẫn cần người rà.

## Phương án đã loại

- Coi cả hai bản có hiệu lực độc lập. Khi khác nhau sẽ thiếu cách phân xử.
- Tự ghi ngày để theo dõi bản dịch. Ngày không xác định được nội dung cụ thể đã được dịch.

## Nguồn

- [Hợp đồng brainstorm nền móng](../../../plans/reports/brainstorm-261122-1931-ariadnevfeed-foundation.md)
- [Kế hoạch nền móng](../../../plans/261122-1512-foundation-scaffold-and-governance/plan.md)
- [Phase bộ luật workspace](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-01-workspace-rulebook.md)
