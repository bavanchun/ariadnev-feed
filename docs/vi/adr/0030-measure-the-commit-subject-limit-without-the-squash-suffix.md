---
source: docs/adr/0030-measure-the-commit-subject-limit-without-the-squash-suffix.md
source_sha256: 697e14a942a2694168c2bc9f1ce7ed01a04eaa7ab635854c55bc9ea3aa218d7a
---

# 0030 Đo giới hạn tiêu đề commit không tính hậu tố squash

## Trạng thái

Đã chấp thuận ngày 2026-11-24, do Vchun-Lead (phó trưởng dự án) duyệt theo quyền giai đoạn mà chủ dự án đã ủy quyền (quy tắc phó trưởng dự án ngày 2026-11-24 03:33). Được xử lý như một ngoại lệ CORE-13: bổ sung cách đo độ dài tiêu đề commit theo CORE-03 và CORE-13 mà không sửa `docs/rules/00-core.md`.

Dòng quyết định: "Approved by Vchun-Lead under the owner's delegated stage authority (deputy lead rule, 2026-11-24 03:33): measure the 100-character commit subject limit without a single trailing GitHub squash suffix."

## Bối cảnh

Bước kiểm tiêu đề pull request dùng chung chấp nhận tiêu đề theo Conventional Commits tối đa 100 ký tự. Khi một nhánh làm việc đi vào `develop` bằng squash merge (ADR 0003, CORE-04), GitHub tự gắn thêm ` (#<digits>)` vào cuối tiêu đề để tạo tiêu đề commit. Khi pull request phát hành sau đó merge `develop` vào `main`, workflow policy dùng chung kiểm từng commit trong dải phát hành bằng `check-commit-msg.sh`, dẫn tới từ chối các commit trên `develop` vốn không thể viết lại lịch sử.

Hai commit backend trên `develop` gặp mâu thuẫn này: `ba9b3e7` (103 ký tự, pull request `#28`) và `5718765` (102 ký tự, pull request `#17`). Cả hai đều đã qua bước kiểm tiêu đề pull request và chỉ trượt bước kiểm thông điệp commit ở độ dài tiêu đề. Vì những tiêu đề trước đây bị từ chối nay sẽ được chấp nhận, thay đổi này được ghi nhận là một ngoại lệ CORE-13.

## Quyết định

Giữ nguyên giới hạn tiêu đề commit và pull request ở mức 100 ký tự. Trong `policy/hooks/check-commit-msg.sh`, chỉ loại tối đa một hậu tố ` (#<digits>)` ở cuối dòng ngay trước bước kiểm độ dài. Không thêm cờ CLI mới; thông điệp commit và tiêu đề pull request dùng chung một hành vi.

Mọi thứ khác trong hook vẫn bị cấm và giữ nguyên: định dạng Conventional Commits, tiếng Anh, không ghi công cụ AI hay biểu tượng robot, không mã luật, không số phase, và chính giới hạn 100 ký tự (kể cả mọi chuỗi ` (#<digits>)` nằm giữa tiêu đề hay hậu tố thứ hai ở cuối dòng) đều vẫn chạy trên toàn bộ thông điệp.

## Hệ quả

Cả bước kiểm tiêu đề pull request và bước kiểm thông điệp commit đều áp cùng một giới hạn 100 ký tự lên phần nội dung tác giả đã viết. `scripts/test-policy-hooks.sh` bảo vệ ranh giới 100/101 ký tự, việc bỏ một hậu tố ở cuối dòng, từ chối hậu tố nằm giữa tiêu đề và từ chối hai hậu tố liên tiếp ở cuối dòng. Theo GIT-06, workspace sinh lại `.policy/` bằng `policy/sync.sh .` và cập nhật `POLICY_BUNDLE_SHA256` trong `.github/workflows/policy.yml`, còn từng repo con đồng bộ lại `.policy/` và nâng SHA ghim của workflow `policy`.

## Phương án đã loại

- Gỡ check `required` trên `main` hoặc thêm tài khoản vượt cổng (bypass actor). Từ chối: làm mất cổng phát hành cho cả bản phát hành, vi phạm CORE-13.
- Viết lại lịch sử `develop` đã merge hoặc loại trừ commit khỏi dải phát hành. Không khả thi dưới bảo vệ nhánh và GitFlow; một commit revert cũng không xoá được tiêu đề của commit trước đó trong lịch sử.

## Nguồn

- [ADR 0003 Dùng GitFlow và GitHub Pro với tài khoản chung](0003-use-gitflow-and-github-pro.md)
- [ADR 0018 Phân phối policy dùng chung](0018-distribute-shared-policy.md)
- [ADR 0028 Cho phép 0BSD cho gói runtime](0028-allow-0bsd-for-runtime-packages.md)
- [Luật lõi](../rules/00-core.md)
- [Luật quy trình Git](../rules/git-workflow.md)
