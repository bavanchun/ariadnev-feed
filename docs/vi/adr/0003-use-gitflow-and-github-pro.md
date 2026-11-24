---
source: docs/adr/0003-use-gitflow-and-github-pro.md
source_sha256: ec08e5abf55de48d1fed03703240362ff76cee9e927d381b4412eba7f92a82b8
---

# 0003 Dùng GitFlow và GitHub Pro với tài khoản chung

## Trạng thái

Đã chấp thuận ngày 2026-11-22.

Được [ADR 0031](0031-name-the-git-agent-as-the-only-main-merger.md) sửa đổi ngày 2026-11-24: chỉ agent git được merge vào `main`, kèm lời đồng ý của chủ dự án cho repo và phiên bản đó.

## Bối cảnh

Dự án dùng các repo private dưới một tài khoản chủ dự án. GitHub Pro hỗ trợ ruleset cho các nhánh này. Chủ dự án và agent dùng chung `bavanchun`, trong khi tác giả pull request không thể tự phê duyệt pull request của mình.

## Quyết định

Dùng GitFlow với nhánh mặc định `develop` và nhánh `main` cho release và hotfix. Agent được squash-merge nhánh làm việc vào `develop` khi CI xanh. Mỗi lần merge vào `main` cần chủ dự án đồng ý rõ ràng. Dùng merge commit cho release và hotfix vào `main` và khi merge ngược `main` về `develop`. Đặt số lượt duyệt bắt buộc bằng 0 và yêu cầu check `required` sau khi bật cưỡng chế.

## Hệ quả

Chủ dự án chấp nhận rằng CI chạy workflow do chính pull request định nghĩa. Với số lượt duyệt bắt buộc bằng 0, GitHub không ngăn được pull request tự nới CI, kể cả khi bỏ `policy` mà check `required` vẫn xanh. Giảm rủi ro bằng hợp đồng CI do `policy` kiểm, mã băm gói policy đã ghim, hook của agent và cổng tuân thủ ở từng mốc. Hook của agent chỉ áp dụng cho Claude Code. Xét lại cách dùng danh tính và duyệt khi có repo mở public hoặc khi người thứ hai tham gia.

## Phương án đã loại

- GitHub Free cho các repo private. Gói này thiếu các biện pháp bảo vệ phía máy chủ mà GitFlow cần.
- Tài khoản agent hoặc bot riêng với yêu cầu duyệt độc lập. Chủ dự án chọn dùng chung danh tính khi phát triển một mình.

## Nguồn

- [Kế hoạch nền móng](../../../plans/261122-1512-foundation-scaffold-and-governance/plan.md)
- [Nghiên cứu frontend và quản trị](../../../plans/reports/researcher-261122-2159-frontend-infra-governance.md)
- [Phase hạ tầng và quản trị](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-05-infra-scaffold-and-github-governance.md)
- [Phase kiểm tuân thủ và duyệt mốc](../../../plans/261122-1512-foundation-scaffold-and-governance/phase-07-conformance-gate-and-milestone-review.md)
