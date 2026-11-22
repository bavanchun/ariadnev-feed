---
source: docs/adr/0018-distribute-shared-policy.md
source_sha256: fc09a18101a9dde2acaee0ae4f1cc54957fa6d762a9d36c675e3f4e8468e915d
---

# 0018 Phát hành một gói policy dùng chung

## Trạng thái

Đã chấp thuận ngày 2026-11-22.

## Bối cảnh

Bốn repo cần chung hợp đồng cưỡng chế và phải tái tạo được gói policy đã dùng cho một lượt chạy CI cụ thể.

## Quyết định

Giữ nguồn tại `policy/` của workspace và dùng `policy/sync.sh` để sinh `.policy/` ở cả bốn repo. Ghim mã băm gói mong đợi trong workflow dùng chung, để việc tự tạo lại checksum ở repo nhận không đủ để xác thực gói. Hợp đồng CI gồm job `policy` dùng workflow chung và job `required` tổng hợp mọi job còn lại. Repo con ghim workflow chung theo commit SHA. Workspace gọi workflow cục bộ.

## Hệ quả

Đổi policy nguồn, sinh lại gói cho workspace và cập nhật mã băm mong đợi trong cùng một pull request ở workspace. Sau khi merge, mỗi repo con cập nhật gói và SHA workflow trong cùng một pull request của repo đó. Giới hạn về tính toàn vẹn của workflow được ghi trong [ADR 0003](0003-use-gitflow-and-github-pro.md).

## Phương án đã loại

- Duy trì các bản luật riêng. Các thay đổi nhỏ dễ khiến các repo lệch nhau.
- Chỉ tin checksum ở mỗi repo nhận. Khi bản sao thay đổi sẽ thiếu căn cứ đối chiếu độc lập.
- Tham chiếu nhánh dùng chung luôn thay đổi. Khó tái tạo các lượt chạy CI cũ.

## Nguồn

- [Kế hoạch nền móng](../../../plans/261122-1512-foundation-scaffold-and-governance/plan.md)
- [Phase bộ luật workspace](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-01-workspace-rulebook.md)
- [Phase kiểm tuân thủ và duyệt mốc](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-07-conformance-gate-and-milestone-review.md)
