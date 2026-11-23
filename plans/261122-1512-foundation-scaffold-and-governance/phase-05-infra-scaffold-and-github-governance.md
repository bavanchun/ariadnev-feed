---
phase: 5
title: "Phase 5: Infra scaffold and GitHub governance"
status: complete
priority: P1
effort: 1.5d
dependencies: [1]
---

# Phase 5: Infra scaffold and GitHub governance

## Overview

Đưa cấu hình bốn repo GitHub vào OpenTofu và bật ruleset trên `main` và `develop`, để GitHub từ chối push thẳng, push ép, xoá nhánh và merge khi CI đỏ. Tài nguyên Cloudflare cho sản phẩm chưa làm ở đây, trừ bucket R2 lưu state.

## Context

- Repo: `infra/` (GitHub `bavanchun/ariadnev-feed-infra`). Sở hữu toàn bộ thư mục này.
- Chạy song song với phase 3, 4, 6. Điều kiện trước: phase 1 đã merge và điều phối viên đã cho `POLICY_SHA`.
- Phase này thay đổi cấu hình thật trên GitHub. Bốn repo đã tồn tại và đang private: chỉ được `import` vào state, không tạo lại, không xoá, không đổi chế độ hiển thị.
- Mọi lần `tofu apply`, kể cả lần hoàn tác, cần chủ dự án đồng ý trong phiên làm việc sau khi xem bản plan (CORE-16).
- Luật áp dụng: `core.md`, `git-workflow.md`, `security.md`, `dependencies-and-licences.md`.

## Limits of enforcement

Ruleset chặn được: push thẳng, push ép, xoá nhánh, merge khi check `required` chưa xanh, kiểu merge sai trên `main`. Ruleset không chặn được một PR tự sửa workflow CI của chính nó, vì tài khoản dùng chung và số duyệt bắt buộc là 0. Phần đó do job `policy`, hook của agent và cổng tuân thủ đảm nhận; rủi ro còn lại ghi ở ADR 0003.

## Owner prerequisites

| Việc | Yêu cầu | Nếu thiếu |
|---|---|---|
| GitHub Pro | Chủ dự án xác nhận đã nâng cấp ngày 2026-11-22 | Bước 8 kiểm lại; nếu GitHub từ chối thì dừng và báo |
| Bucket R2 và khoá R2 | Token chỉ có quyền đọc ghi object trên đúng một bucket lưu state, không phải token toàn tài khoản | Dừng trước `tofu init`; không dùng state local thay thế |
| Token GitHub cho IaC | Ưu tiên fine-grained PAT chỉ trên bốn repo, quyền Administration và Contents, có hạn dùng. Nếu chủ dự án chọn dùng token của phiên `gh` thì ghi quyết định đó vào ADR 0016 | Dừng trước bước import |
| Mật khẩu mã hoá state | Chủ dự án lưu một bản trong trình quản lý mật khẩu của mình | Dừng trước `tofu init` |

Giá trị truyền qua biến môi trường do chủ dự án đặt: `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `TF_VAR_state_passphrase`, `GITHUB_TOKEN`. Tài liệu chỉ ghi tên biến. Dùng `ak-vault` để lưu và lấy.

## Skills

`ak-docs-seeker` (tài liệu OpenTofu và provider GitHub, bắt buộc trước khi viết resource), `ak-devops`, `ak-github` (cấu hình repo, Actions), `ak-vault` (secret), `ak-security`, `ak-folder-context`, `ak-debug` rồi `ak-fix` khi có lỗi, `ak-git`.

## Pinned versions

| Thành phần | Phiên bản (kiểm chứng 2026-11-22) |
|---|---|
| OpenTofu | 1.13.9, ghim bằng `.opentofu-version` và `required_version` |
| Provider `integrations/github` | 6.13.0, có file khoá provider |
| `opentofu/setup-opentofu` | v2.0.2, ghim SHA |

Provider Cloudflare chưa khai báo vì chưa có resource nào dùng tới. Terraform bị cấm theo CORE-01 (giấy phép BSL).

## Architecture

```
infra/
  .opentofu-version
  modules/
    github-repository/        cấu hình repo và ruleset cho một repo; nhận tên repo và tham số
  stacks/
    github/                   gọi module cho từng repo, khoá theo tên repo; backend R2; mã hoá state và plan
      settings.auto.tfvars    tham số không bí mật, có commit; chứa enforce_checks
  tools/review-plan.sh        đọc bản plan dạng JSON và từ chối thay đổi nguy hiểm
  docs/runbooks/              bootstrap state, import repo, áp thay đổi, hoàn tác, xoay mật khẩu state
  docs/vi/runbooks/
  .policy/  .github/  .claude/settings.json  lefthook.yml  cliff.toml  .gitignore
  AGENTS.md  CLAUDE.md  README.md  docs/vi/_root/
```

Danh sách repo trong `stacks/github` phải trùng `.policy/repos.txt`; một test của stack kiểm điều đó. Gỡ một repo khỏi danh sách tương đương lệnh lưu trữ repo đó: runbook ghi rõ và `review-plan.sh` từ chối.

## GitHub configuration managed as code

| Hạng mục | Giá trị |
|---|---|
| Chế độ hiển thị | `visibility = "private"` khai báo tường minh cho cả bốn repo |
| Nhánh mặc định | `develop` |
| Kiểu merge của repo | Bật squash và merge commit, tắt rebase; tự xoá nhánh sau merge |
| Ruleset `develop` | Chặn push thẳng, push ép, xoá; bắt buộc PR, số duyệt bắt buộc là 0; cho phép squash và merge commit (merge commit dành cho merge ngược từ `main`); bắt buộc check `required` khi `enforce_checks = true` |
| Ruleset `main` | Chặn push thẳng, push ép, xoá; bắt buộc PR, số duyệt 0; chỉ cho merge commit; bắt buộc check `required` khi `enforce_checks = true` |
| Nhánh nguồn của PR vào `main` | Kiểm ở job `policy` bằng `check-branch-name.sh <nguồn> main`, vì điều kiện này của ruleset chưa được xác nhận có trên gói Pro [UNVERIFIED] |
| Actions | Chỉ cho action ghim SHA đầy đủ; quyền mặc định của `GITHUB_TOKEN` là chỉ đọc; workspace cho repo cùng chủ dùng workflow dùng chung (tiếp quản thiết lập ban đầu của phase 1) |
| An toàn | `lifecycle { prevent_destroy = true }` trên mọi repo; `archive_on_destroy = true` |

`enforce_checks` nằm trong `settings.auto.tfvars`, giá trị ban đầu `false`. Phase 7 đổi thành `true` bằng một PR vào repo này, rồi mới áp.

## Plan review

`tools/review-plan.sh` nhận đầu ra của `tofu show -json <file plan>` và thoát mã khác 0 khi có: thao tác xoá bất kỳ resource nào; thao tác tạo một repository; thay đổi thuộc tính `visibility` hoặc `archived`. Mọi thay đổi tại chỗ còn lại được in thành danh sách để chủ dự án đọc trước khi đồng ý. File plan được mã hoá và bị `.gitignore` loại (`*.tfplan`); không chép plan vào `plans/reports/`.

## Implementation Steps

1. Tạo worktree của workspace tại `POLICY_SHA` trong một thư mục tạm và chạy `bash <thư mục tạm>/policy/sync.sh /Users/vchun/Codes/My-projects/AriadnevFeed/infra`. Tạo nhánh `feature/github-governance` từ `develop`.
2. Cài OpenTofu 1.13.9; tra tài liệu resource của provider GitHub cho repository, ruleset và cấu hình Actions.
3. Viết các runbook trước khi áp bất cứ gì: bootstrap state (chủ dự án tạo bucket và khoá), import, áp thay đổi theo từng repo, hoàn tác (thứ tự gỡ ruleset và trả nhánh mặc định), lưu và xoay mật khẩu state.
4. Viết `modules/github-repository`, `stacks/github` với backend S3 trỏ vào R2 (`use_lockfile = true`), khối mã hoá cho cả state lẫn plan, và `tools/review-plan.sh`.
5. `tofu init`. Thử khoá state: chạy `tofu apply` và để yên ở lời nhắc xác nhận, rồi ở cửa sổ khác chạy `tofu plan -lock-timeout=0`; kỳ vọng lỗi khoá và thấy object khoá trong bucket. Huỷ lệnh apply. Ghi kết quả vào PR để phase 2 cập nhật ADR 0016.
6. `tofu import` bốn repo đang có.
7. `tofu plan -out` rồi `tools/review-plan.sh`. Kết quả phải là: không tạo repo, không xoá gì, không đổi `visibility` hay `archived`. Sửa cấu hình cho tới khi đạt.
8. Trình danh sách thay đổi của riêng repo `ariadnev-feed-infra` cho chủ dự án; sau khi được đồng ý, áp cho repo đó bằng `-target`. Đây cũng là phép kiểm gói Pro: nếu GitHub từ chối ruleset thì dừng và báo.
9. Trình danh sách thay đổi của ba repo còn lại; sau khi được đồng ý, áp lần lượt từng repo bằng `-target`, kiểm `tofu plan` sau mỗi lần. Nếu một lần áp dừng giữa chừng thì làm theo runbook hoàn tác cho repo đó trước khi sang repo kế.
10. `tofu plan` toàn stack: không còn thay đổi.
11. Viết `ci.yml` theo hợp đồng CI: job `policy`; job `verify` chạy `tofu fmt -check -recursive`, `tofu validate`, `tofu test` không cần thông tin đăng nhập; job `required`. CI không giữ khoá cloud nào ở giai đoạn này.
12. Viết `lefthook.yml` (mở rộng `.policy/lefthook-base.yml`, thêm `tofu fmt -check`), `cliff.toml`, `.claude/settings.json`, `AGENTS.md`, `CLAUDE.md`, `README.md` và bản dịch; chạy `bash .policy/check-docs-parity.sh .` và `bash .policy/hooks/check-ci-contract.sh .github/workflows/ci.yml opentofu`.
13. Mở PR vào `develop`; CI xanh; merge bằng squash.

## Todo

- [x] Nhận `.policy/` từ `POLICY_SHA` và tạo nhánh làm việc
- [x] Viết năm runbook trước khi áp
- [x] Viết module `github-repository`, stack `github`, `review-plan.sh`
- [x] Khởi tạo backend R2 có mã hoá state và plan
- [x] Thử khoá state bằng cách giữ khoá có chủ đích
- [x] Import bốn repo
- [x] `review-plan.sh` đạt: không tạo, không xoá, không đổi hiển thị
- [x] Áp cho repo infra sau khi chủ dự án đồng ý
- [x] Áp lần lượt ba repo còn lại sau khi chủ dự án đồng ý
- [x] `tofu plan` toàn stack không còn thay đổi
- [x] Viết CI đạt hợp đồng CI, không giữ khoá cloud
- [x] Viết hook, git-cliff, `.claude/settings.json`, tài liệu và bản dịch
- [x] PR vào `develop`, CI xanh, merge

## Success Criteria

- `tofu fmt -check -recursive && tofu validate` thoát mã 0 trong `stacks/github`.
- `tofu plan` sau khi áp báo không có thay đổi.
- `gh repo view bavanchun/<repo> --json defaultBranchRef,visibility` trả `develop` và `PRIVATE` cho cả bốn repo.
- `gh api repos/bavanchun/<repo>/rulesets` liệt kê ruleset cho `main` và `develop` ở cả bốn repo.
- Push thẳng: tạo một commit rỗng trên nhánh tạm rồi `git push origin HEAD:develop`; GitHub phải từ chối. Commit rỗng được chọn để nếu ruleset không chặn thì `develop` cũng không nhận thay đổi nội dung nào.
- Push ép và xoá nhánh: không thử thật, vì nếu không bị chặn thì `develop` hỏng. Xác nhận bằng cách đọc `gh api repos/bavanchun/<repo>/rules/branches/develop` và thấy luật `non_fast_forward` cùng `deletion`.
- Đưa cho `review-plan.sh` một plan mẫu có `visibility` đổi sang `public`: script thoát mã khác 0.
- File state trong R2 không đọc được ở dạng văn bản thường.
- `bash .policy/hooks/check-ci-contract.sh .github/workflows/ci.yml opentofu` thoát mã 0 và job `required` xanh trên PR.

## Risk Assessment

| Giả định | Dấu hiệu sai | Xử lý |
|---|---|---|
| Tài khoản đã ở gói Pro | API ruleset trả lỗi cần nâng cấp ở bước 8 | Dừng, báo chủ dự án; không chuyển repo sang public |
| `use_lockfile` hoạt động trên R2 | Lệnh `plan` thứ hai vẫn chạy khi khoá đang giữ | Runbook quy định chỉ một người áp tại một thời điểm; ghi rủi ro vào ADR 0016 |
| Provider có resource cho quyền truy cập workflow và ghim SHA | Không tìm thấy resource | Giữ lệnh `gh api` trong runbook, ghi rõ phần chưa nằm trong IaC |
| `import` không làm đổi repo | Plan hiện thao tác thay thế hoặc đổi hiển thị | `review-plan.sh` từ chối; sửa cấu hình cho khớp trạng thái thật |
| Áp ruleset giữa đợt B không làm kẹt PR đang mở của phase 3, 4, 6 | PR không merge được | `enforce_checks` còn `false` nên chỉ yêu cầu đi qua PR, đúng luật sẵn có |
| Mật khẩu state không mất | Không giải mã được state | Khôi phục từ bản chủ dự án lưu; nếu mất hẳn thì import lại bốn repo theo runbook |

## Security Considerations

- Token và khoá không lưu vào file; không secret nào đi vào file `tfvars` được commit.
- State và plan mã hoá phía client; bucket không public.
- Agent không tự chạy `tofu apply` hay `tofu destroy`: hook của agent hỏi chủ dự án ở mỗi lần.
