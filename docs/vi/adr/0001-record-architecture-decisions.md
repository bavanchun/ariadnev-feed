---
source: docs/adr/0001-record-architecture-decisions.md
source_sha256: 6665564e39d36b32741393d1b7d313e7640f2a5394cbb749378ca4ba6ffdc60e
---

# 0001 Ghi hồ sơ quyết định kiến trúc

## Trạng thái

Đã chấp thuận ngày 2026-11-22.

## Bối cảnh

AriadnevFeed có nhiều repo và giai đoạn triển khai. Người đóng góp cần tìm lại được lý do của những quyết định có hiệu lực lâu hơn một nhiệm vụ, kể cả những đánh đổi khó thấy trong mã nguồn.

## Quyết định

Dùng hồ sơ quyết định kiến trúc (ADR) khi một lựa chọn làm thay đổi đáng kể kiến trúc, hợp đồng công khai hoặc giữa các repo, cách quản trị hay ràng buộc vận hành lâu dài. Ghi hồ sơ khi quyết định được chấp thuận. Dùng số tiếp theo trong `docs/adr/NNNN-<kebab-case>.md` và giữ nguyên số khi có quyết định thay thế.

Mỗi ADR có sáu mục theo thứ tự. Trạng thái ghi nhận việc chấp thuận hoặc thay thế. Bối cảnh nêu vấn đề và ràng buộc. Quyết định nêu lựa chọn. Hệ quả giải thích các đánh đổi. Phương án đã loại giải thích vì sao không chọn các hướng khác. Nguồn dẫn tới bằng chứng. Khi ghi phiên bản thư viện, ghi kèm ngày kiểm chứng. Duy trì bản tiếng Việt tương ứng theo [ADR 0017](0017-english-source-and-vietnamese-translations.md).

## Hệ quả

ADR mới có thể thay thế một ADR trước đó và liên kết về hồ sơ cũ. Kế hoạch theo dõi việc thực hiện, còn bộ luật quy định cách làm và cơ chế cưỡng chế.

## Phương án đã loại

- Dựa vào kế hoạch và lịch sử trao đổi. Các nguồn này lưu bối cảnh từng việc nhưng khó dùng để tra cứu quyết định lâu dài.
- Ghi mọi chi tiết triển khai. Có thể tra những lựa chọn cục bộ thông thường trong mã nguồn và bài kiểm thử.

## Nguồn

- [Phase hồ sơ quyết định](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-02-decision-records-and-roadmap.md)
- [Hợp đồng brainstorm nền móng](../../../plans/reports/brainstorm-261122-1931-ariadnevfeed-foundation.md)
