---
phase: 5
title: "Phase 5: Infra scaffold and GitHub governance"
status: todo
priority: P1
effort: 1d
dependencies: [1]
---

# Phase 5: Infra scaffold and GitHub governance

## Overview

Đưa cấu hình bốn repo GitHub vào OpenTofu và bật ruleset trên `main` và `develop`, để GitHub tự từ chối thao tác trái luật. Tài nguyên Cloudflare cho sản phẩm chưa làm ở đây, trừ bucket R2 lưu state.

## Context

- Repo: `infra/` (GitHub `bavanchun/ariadnev-feed-infra`). Sở hữu toàn bộ thư mục này.
- Chạy song song với phase 3, 4, 6. Điều kiện trước: phase 1 đã merge.
- Phase này thay đổi cấu hình thật trên GitHub. Bốn repo đã tồn tại: chỉ được `import` vào state, không tạo lại, không xoá.
- Luật áp dụng: `00-core.md`, `git-workflow.md`, `security.md`, `dependencies-and-licences.md`.

## Owner prerequisites

| Việc | Vì sao | Nếu thiếu |
|---|---|---|
| Tài khoản `bavanchun` ở gói GitHub Pro | Ruleset trên repo private chỉ có từ gói Pro | Viết code và `tofu validate` vẫn làm được; dừng trước bước `apply` ruleset và báo lại |
| Bucket R2 và cặp khoá truy cập R2 | Lưu state từ xa | Dừng trước `tofu init`; không dùng state local thay thế |
| Mật khẩu mã hoá state | Mã hoá state phía client | Như trên |

Giá trị secret truyền qua biến môi trường do chủ dự án đặt (`AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `TF_VAR_state_passphrase`, `GITHUB_TOKEN`). Tài liệu chỉ ghi tên biến. Dùng `ak-vault` để lưu và lấy.

## Skills

`ak-docs-seeker` (tài liệu OpenTofu và hai provider, bắt buộc trước khi viết resource), `ak-devops` (Cloudflare, CI), `ak-github` (cấu hình repo, nhãn, Actions), `ak-vault` (secret), `ak-security`, `ak-folder-context`, `ak-debug` rồi `ak-fix` khi có lỗi, `ak-git`.

## Pinned versions

| Thành phần | Phiên bản (kiểm chứng 2026-11-22) |
|---|---|
| OpenTofu | 1.13.9, ghim bằng `.opentofu-version` và `required_version` |
| Provider `integrations/github` | 6.13.0 |
| Provider `cloudflare/cloudflare` | 5.29.0, chỉ khai báo khi có resource dùng tới |
| `opentofu/setup-opentofu` | v2.0.2, ghim SHA |

Terraform bị cấm theo CORE-01 (giấy phép BSL).

## Architecture

```
infra/
  .opentofu-version
  modules/
    github-repository/        cấu hình repo, ruleset, nhãn; nhận tên repo và tham số
  stacks/
    github/                   gọi module cho từng repo trong danh sách; backend R2; mã hoá state
  docs/runbooks/              bootstrap state, import repo, áp thay đổi, khôi phục
  docs/vi/runbooks/
  .policy/  .github/  lefthook.yml  renovate.json
  AGENTS.md  CLAUDE.md  README.md  docs/vi/_root/
```

Danh sách repo trong `stacks/github` phải trùng `.policy/repos.txt`; một test của stack kiểm điều đó.

## GitHub configuration managed as code

| Hạng mục | Giá trị |
|---|---|
| Nhánh mặc định | `develop` |
| Kiểu merge | Bật squash và merge commit, tắt rebase; tự xoá nhánh sau merge |
| Ruleset `develop` | Chặn push thẳng, chặn push ép, chặn xoá; bắt buộc PR, số duyệt bắt buộc là 0; bắt buộc status check `required` khi `enforce_checks = true` |
| Ruleset `main` | Như `develop`; chỉ nhận PR từ `release/*` và `hotfix/*` nếu GitHub hỗ trợ điều kiện này trên gói Pro, nếu không thì kiểm bằng job `policy` [UNVERIFIED] |
| Actions | Chỉ cho action ghim SHA đầy đủ; quyền mặc định của `GITHUB_TOKEN` là chỉ đọc; workspace cho repo cùng chủ dùng workflow tái sử dụng |
| Nhãn | Bộ nhãn chung: loại thay đổi, repo, mức ưu tiên |
| An toàn | `lifecycle { prevent_destroy = true }` trên mọi repo; `archive_on_destroy = true` |

Số duyệt bắt buộc là 0 vì agent và chủ dự án dùng chung một tài khoản (ADR 0003): GitHub không cho tác giả tự duyệt PR của mình.

Biến `enforce_checks` mặc định `false`. Phase 7 áp lại với `true` sau khi job `required` của cả bốn repo đã chạy xanh ít nhất một lần.

## Implementation Steps

1. Chạy `bash ../policy/sync.sh infra`; tạo nhánh `feature/github-governance` từ `develop`.
2. Cài OpenTofu 1.13.9; tra tài liệu resource của provider GitHub cho repository, ruleset, nhãn và cấu hình Actions.
3. Viết runbook bootstrap: chủ dự án tạo bucket R2 và khoá; ghi tên biến môi trường.
4. Viết `modules/github-repository` và `stacks/github` với backend S3 trỏ vào R2 (`use_lockfile = true`) và khối mã hoá state.
5. `tofu init`, rồi thử khoá state: chạy hai lệnh `tofu plan` đồng thời và xác nhận lệnh thứ hai bị từ chối vì state đang khoá. Ghi kết quả vào ADR 0016.
6. `tofu import` bốn repo đang có. Chạy `tofu plan` và đọc từng dòng: không được có thao tác tạo mới hay xoá repo nào.
7. Xác nhận gói tài khoản bằng cách áp ruleset cho riêng repo `ariadnev-feed-infra` trước. Nếu GitHub trả lỗi do gói Free thì dừng và báo chủ dự án.
8. Trình bản `tofu plan` đầy đủ cho chủ dự án; chỉ `tofu apply` sau khi được đồng ý.
9. Viết `ci.yml`: job `policy`; job `verify` chạy `tofu fmt -check -recursive`, `tofu validate` và `tofu test` không cần thông tin đăng nhập; job tổng hợp `required`. CI không giữ khoá cloud nào ở giai đoạn này.
10. Viết `lefthook.yml` (thêm `tofu fmt -check`), `renovate.json` trỏ registry OpenTofu, `AGENTS.md`, `CLAUDE.md`, `README.md`, runbook và bản dịch.
11. Mở PR vào `develop`; CI xanh; merge bằng squash.

## Todo

- [ ] Nhận `.policy/` và tạo nhánh làm việc
- [ ] Viết runbook bootstrap state
- [ ] Viết module `github-repository` và stack `github`
- [ ] Khởi tạo backend R2 và thử khoá state
- [ ] Import bốn repo, `plan` không có tạo mới hay xoá
- [ ] Áp ruleset thử trên repo infra để xác nhận gói Pro
- [ ] Trình `plan` cho chủ dự án và `apply` sau khi được đồng ý
- [ ] Viết CI không giữ khoá cloud
- [ ] Viết hook, Renovate, `AGENTS.md`, `CLAUDE.md`, `README.md`, runbook và bản dịch
- [ ] PR vào `develop`, CI xanh, merge

## Success Criteria

- `tofu fmt -check -recursive && tofu validate` thoát mã 0 trong `stacks/github`.
- `tofu plan` sau khi áp báo không có thay đổi.
- `gh repo view bavanchun/<repo> --json defaultBranchRef` trả `develop` cho cả bốn repo.
- `gh api repos/bavanchun/<repo>/rulesets` liệt kê ruleset cho `main` và `develop` ở cả bốn repo.
- `git push origin develop` với một commit thử bị GitHub từ chối.
- `git push --force origin develop` bị từ chối.
- File state trong R2 không đọc được ở dạng văn bản thường.
- `grep -rn 'terraform {' stacks modules | grep -v required` không cho thấy backend local nào.

## Risk Assessment

| Giả định | Dấu hiệu sai | Xử lý |
|---|---|---|
| Tài khoản đã ở gói Pro | API ruleset trả lỗi 403 hoặc thông báo cần nâng cấp | Dừng, báo chủ dự án; không chuyển repo sang public |
| `use_lockfile` hoạt động trên R2 | Hai `plan` đồng thời cùng chạy được | Quy định chỉ một người áp tại một thời điểm trong runbook và ghi rủi ro vào ADR 0016 |
| Provider GitHub có resource cho quyền truy cập workflow và ghim SHA | Không tìm thấy resource | Dùng `gh api` trong một script có trong runbook, ghi rõ phần chưa nằm trong IaC |
| `import` không làm đổi repo | `plan` hiện thao tác thay thế repo | Không áp; sửa cấu hình cho khớp trạng thái thật |
| Ruleset lọc được nhánh nguồn của PR | Không có điều kiện tương ứng trên gói Pro | Kiểm ở job `policy` bằng `check-branch-name.sh` |

## Security Considerations

- Token GitHub dùng lúc `apply` lấy từ phiên `gh` của chủ dự án, không lưu vào file.
- State chứa cấu hình repo; mã hoá phía client và bucket không public.
- Không secret nào đi vào biến `tfvars` được commit.
