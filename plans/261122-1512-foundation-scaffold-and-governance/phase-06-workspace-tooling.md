---
phase: 6
title: "Phase 6: Workspace tooling"
status: complete
priority: P2
effort: 1d
dependencies: [1]
---

# Phase 6: Workspace tooling

## Overview

Viết các script để một worker mới dựng được toàn bộ workspace bằng một lệnh và kiểm được sự tuân thủ luật trên cả bốn repo, cùng CI của chính repo workspace.

## Context

- Repo: workspace. Làm trong một git worktree riêng tạo từ `origin/develop` sau khi phase 1 đã merge; không làm trong thư mục gốc.
- Chạy song song với phase 3, 4, 5, nên lúc viết script các repo con có thể chưa có gì. Script phải xử lý được trạng thái đó; lần chạy đầy đủ thuộc phase 7.
- Sở hữu: `scripts/**`, `README.md`, `docs/README.md`, `docs/vi/README.md`, `docs/vi/_root/README.md`, `.github/workflows/ci.yml`, `.github/pull_request_template.md`, `lefthook.yml`, `cliff.toml`, `.gitignore`.
- Không sửa `policy/**`, `.policy/**`, `docs/rules/**`, `docs/adr/**`: chúng thuộc phase 1 và 2.
- Script ở đây chỉ đọc repo con. Ngoại lệ duy nhất: `bootstrap.sh` clone repo còn thiếu và cài hook git.
- Luật áp dụng: `core.md`, `git-workflow.md`, `documentation.md`.

## Skills

`ak-worktree`, `ak-git`, `ak-github` (đọc cấu hình repo qua `gh`), `ak-project-organization`, `ak-docs` (README và mục lục tài liệu), `ak-security`, `ak-debug` khi script cho kết quả lạ.

## Requirements

- [x] Script viết bằng Bash, bắt đầu bằng `set -euo pipefail`, qua được `shellcheck`.
- [x] Mọi script lặp theo `.policy/repos.txt`; không ghi cứng tên repo.
- [x] Thư mục gốc của workspace lấy từ biến `WORKSPACE_ROOT`, mặc định là thư mục chứa script, để chạy được từ worktree.
- [x] Ba mã thoát: 0 là đạt, 1 là vi phạm, 2 là chưa đủ điều kiện để kiểm (repo con chưa có file tương ứng).
- [x] Mỗi vi phạm in ra: repo nào, mã luật lấy từ `docs/rules/enforcement-matrix.md`, cách sửa.
- [x] Không script nào tự sửa lỗi nó phát hiện, và không script nào in giá trị secret.

## Scripts

| File | Việc |
|---|---|
| `scripts/doctor.sh` | Kiểm công cụ đã cài và đúng dải phiên bản: git, gh, docker, yq, dotnet, Aspire CLI, node, pnpm, tofu, lefthook, gitleaks, k6, oasdiff. Phiên bản yêu cầu đọc từ `global.json`, `.nvmrc`, `package.json`, `.opentofu-version` của từng repo; repo chưa có file thì báo mã 2 cho mục đó |
| `scripts/bootstrap.sh` | Clone repo con còn thiếu theo `.policy/repos.txt`, checkout `develop`; chạy `lefthook install` trong repo nào đã có `lefthook.yml`, bỏ qua repo chưa có; rồi gọi `doctor.sh` |
| `scripts/check-conformance.sh` | Chạy bảng "Conformance checks" trên cả bốn repo; mỗi mục là một hàm, in kết quả từng mục theo từng repo |

Kiểm tra song ngữ dùng `.policy/check-docs-parity.sh` của phase 1, không viết lại.

## Conformance checks

Mỗi mục áp dụng cho cả bốn repo trừ khi cột "Phạm vi" ghi khác. Cột "Luật" ghi mã CORE khi có; các mục còn lại lấy mã từ `enforcement-matrix.md`.

| Mục | Kiểm gì | Phạm vi | Luật |
|---|---|---|---|
| Gói policy | Mã băm của `.policy/` khớp `POLICY_BUNDLE_SHA256` trong `policy.yml`: với repo con là tại SHA mà repo đó ghim, với workspace là trong cây hiện tại | bốn repo | CORE-15 |
| SHA đã ghim | SHA trong dòng `uses:` của job `policy` là tổ tiên của `origin/develop` của workspace | ba repo con | CORE-16 |
| Hợp đồng CI | `.policy/hooks/check-ci-contract.sh` đạt trên `.github/workflows/ci.yml` với đúng loại repo | bốn repo | CORE-16 |
| File bắt buộc | Có `AGENTS.md`, `CLAUDE.md` (dòng đầu `@AGENTS.md`), `README.md`, `lefthook.yml`, `.claude/settings.json` nối `agent-guard.sh` | bốn repo | theo ma trận |
| Hook | `lefthook.yml` mở rộng `.policy/lefthook-base.yml` | bốn repo | CORE-03 |
| Nhánh | Nhánh mặc định trên GitHub là `develop`; tồn tại `main` và `develop`; repo ở chế độ private | bốn repo | CORE-02 |
| Ruleset | Có ruleset cho `main` và `develop` với luật chặn push ép và xoá nhánh | bốn repo | CORE-04 |
| Lịch sử | `main` là tổ tiên của `develop` (`git merge-base --is-ancestor`) | bốn repo | CORE-04 |
| Hợp đồng API | `openapi/SOURCE` của frontend ghi nguồn `backend`, và SHA-256 của `frontend/openapi/v1.json` bằng SHA-256 của `origin/develop:api/openapi/v1.json` ở backend. Nguồn còn là `seed` thì trả mã 2 | frontend, backend | theo ma trận |
| Song ngữ | `.policy/check-docs-parity.sh` đạt | bốn repo | CORE-07 |
| Gói bị cấm | Script kiểm gói của backend và frontend đạt | backend, frontend | CORE-01 |
| Secret | `gitleaks detect` không phát hiện gì | bốn repo | CORE-06 |

## CI of the workspace repo

`.github/workflows/ci.yml` theo hợp đồng CI, action ghim SHA:

| Job | Việc |
|---|---|
| `policy` | Gọi `./.github/workflows/policy.yml` tại chỗ. Workspace là nơi chứa workflow này, nên gói `.policy/` và hằng số mã băm phải lấy từ cùng một commit; ghim một SHA cũ sẽ làm mọi PR đổi luật tự đỏ |
| `docs` | `.policy/check-docs-parity.sh .`; kiểm liên kết tương đối trong `docs/`; kiểm giới hạn 800 dòng mỗi file |
| `scripts` | `shellcheck` trên `scripts/*.sh`, `policy/*.sh`, `policy/hooks/*.sh`; kiểm `POLICY_BUNDLE_SHA256` khớp gói sinh từ `policy/` |
| `required` | Luôn chạy; đỏ trừ khi mọi job trên có kết quả `success` |

`check-conformance.sh` không chạy trong CI vì CI của một repo không đọc được ba repo private còn lại; nó chạy ở máy và là cổng của phase 7.

## Implementation Steps

1. Tạo worktree và nhánh `feature/workspace-tooling` từ `origin/develop`.
2. Viết `doctor.sh`, rồi `bootstrap.sh`.
3. Viết `check-conformance.sh` theo bảng; chạy với `WORKSPACE_ROOT` trỏ về thư mục gốc để thử trên trạng thái hiện có của repo con.
4. Viết `lefthook.yml` của workspace mở rộng `.policy/lefthook-base.yml`; viết `cliff.toml`; cập nhật `.gitignore`.
5. Viết `ci.yml` và mẫu PR có danh sách kiểm theo CORE-12; chạy `bash .policy/hooks/check-ci-contract.sh .github/workflows/ci.yml workspace`.
6. Viết `README.md` (dự án là gì, bốn repo, bắt đầu bằng `bootstrap.sh`, nơi tìm luật), `docs/README.md` (mục lục tài liệu) và bản dịch; chạy `bash .policy/check-docs-parity.sh .`.
7. Chạy `shellcheck`; mở PR vào `develop`; CI xanh; merge bằng squash.

## Todo

- [x] Tạo worktree và nhánh làm việc
- [x] Viết `doctor.sh` với ba mã thoát
- [x] Viết `bootstrap.sh`, bỏ qua repo chưa có `lefthook.yml`
- [x] Viết `check-conformance.sh` với đủ mười hai mục và cột phạm vi
- [x] Viết `lefthook.yml` và `cliff.toml` của workspace
- [x] Viết `ci.yml` đạt hợp đồng CI và mẫu PR
- [x] Viết `README.md`, `docs/README.md` và bản dịch
- [x] `shellcheck` sạch, PR vào `develop`, merge

## Success Criteria

Các tiêu chí này kiểm được ngay trong phase 6, không cần phase 3, 4, 5 xong:

- `shellcheck scripts/*.sh` thoát mã 0.
- `bash scripts/doctor.sh` in một dòng cho mỗi công cụ; tạm đổi `PATH` để giấu `tofu` thì dòng đó báo thiếu và script thoát mã 1.
- `bash scripts/check-conformance.sh` in kết quả cho mười hai mục trên bốn repo; mục nào repo con chưa có file thì báo mã 2 kèm tên file còn thiếu, không báo đạt.
- Trên một bản chép tạm của một repo có `.policy/`: sửa một ký tự trong `.policy/core.md` thì mục "Gói policy" báo vi phạm, nêu đúng repo và CORE-15.
- `bash .policy/hooks/check-ci-contract.sh .github/workflows/ci.yml workspace` thoát mã 0 và job `required` xanh trên PR.

Lần chạy đầy đủ, đòi mọi mục đạt trên bản clone sạch, thuộc phase 7.

## Risk Assessment

| Rủi ro | Dấu hiệu | Xử lý |
|---|---|---|
| Script phụ thuộc lệnh khác nhau giữa macOS và Linux | `sha256sum` không có trên macOS | Dùng `shasum -a 256`, có sẵn trên cả hai |
| Đường dẫn file ở repo con khác bảng trên | Mục kiểm báo thiếu file dù file có ở chỗ khác | Bảng này là hợp đồng; repo con sửa cho khớp, hoặc đổi bảng qua điều phối viên |
| Kiểm ruleset cần quyền đọc cấu hình repo | `gh api` trả 403 hoặc 404 | Báo mã 2 kèm lý do, không coi là đạt |
