---
phase: 6
title: "Phase 6: Workspace tooling"
status: todo
priority: P2
effort: 0.5d
dependencies: [1]
---

# Phase 6: Workspace tooling

## Overview

Viết các script để một worker mới dựng được toàn bộ workspace bằng một lệnh và kiểm được sự tuân thủ luật trên cả bốn repo, cùng CI của chính repo workspace.

## Context

- Repo: workspace. Chạy song song với phase 3, 4, 5.
- Sở hữu: `scripts/**`, `README.md`, `docs/README.md`, `docs/vi/README.md`, `docs/vi/_root/README.md`, `.github/workflows/ci.yml`, `.github/pull_request_template.md`, `lefthook.yml`, `.gitignore`.
- Không sửa `policy/**`, `docs/rules/**`, `docs/adr/**`: chúng thuộc phase 1 và 2.
- Script chỉ đọc repo con; không script nào ở đây ghi vào `backend/`, `frontend/`, `infra/`.
- Luật áp dụng: `00-core.md`, `git-workflow.md`, `documentation.md`.

## Skills

`ak-git`, `ak-github` (đọc cấu hình repo qua `gh`), `ak-project-organization` (bố cục thư mục), `ak-docs` (README và mục lục tài liệu), `ak-security` (quét secret trong CI), `ak-debug` khi script cho kết quả lạ.

## Requirements

- [ ] Script viết bằng Bash, bắt đầu bằng `set -euo pipefail`, qua được `shellcheck`.
- [ ] Mọi script lặp theo `policy/repos.txt`; không ghi cứng tên repo.
- [ ] Mỗi lần kiểm tra thất bại in ra: repo nào, luật nào (mã luật), cách sửa.
- [ ] Không script nào tự sửa lỗi nó phát hiện; chỉ báo cáo.
- [ ] Không script nào in giá trị secret.

## Scripts

| File | Việc | Mã thoát |
|---|---|---|
| `scripts/doctor.sh` | Kiểm công cụ đã cài và đúng dải phiên bản: git, gh, docker, dotnet, Aspire CLI, node, pnpm, tofu, lefthook, gitleaks. Phiên bản yêu cầu đọc từ `global.json`, `.nvmrc`, `package.json`, `.opentofu-version` của từng repo | 0 khi đủ, 1 khi thiếu |
| `scripts/bootstrap.sh` | Clone repo con còn thiếu theo `policy/repos.txt`, checkout `develop`, chạy `lefthook install` trong từng repo, rồi gọi `doctor.sh` | 0 khi xong |
| `scripts/check-docs-parity.sh` | Với mỗi file tiếng Anh dưới `docs/` (trừ `docs/vi/`): bản dịch tồn tại và `source_sha256` khớp. Nhận tham số thư mục gốc để chạy được trên repo con | 0 khi khớp |
| `scripts/check-conformance.sh` | Chạy toàn bộ bảng "Conformance checks" bên dưới trên cả bốn repo | 0 khi mọi mục đạt |

## Conformance checks

| Mục | Kiểm gì | Luật |
|---|---|---|
| Luật lõi | `.policy/CHECKSUMS` của mỗi repo con khớp checksum tính lại từ `policy/` và `docs/rules/00-core.md` | CORE-11 |
| File bắt buộc | Mỗi repo có `AGENTS.md`, `CLAUDE.md` (dòng đầu `@AGENTS.md`), `README.md`, `lefthook.yml`, `.github/workflows/ci.yml` | AGENT |
| Hook | `lefthook.yml` của mỗi repo mở rộng `.policy/lefthook-base.yml` | CORE-03 |
| Nhánh | Nhánh mặc định trên GitHub là `develop`; tồn tại `main` và `develop` | CORE-02 |
| Ruleset | Có ruleset cho `main` và `develop` | CORE-04 |
| CI | Workflow của mỗi repo có job tên `required` và gọi workflow `policy` theo SHA | CORE-13, CORE-14 |
| Hợp đồng API | `frontend/openapi/v1.json` trùng `backend/api/openapi/v1.json` | API |
| Song ngữ | `check-docs-parity.sh` đạt trên cả bốn repo | CORE-07 |
| Gói bị cấm | Không có gói bị cấm trong `Directory.Packages.props` và `package.json` | CORE-01 |
| Secret | `gitleaks detect` không phát hiện gì trên cả bốn repo | CORE-06 |

## CI of the workspace repo

`.github/workflows/ci.yml`, action ghim SHA:

| Job | Việc |
|---|---|
| `policy` | Gọi `./.github/workflows/policy.yml` tại chỗ |
| `docs` | `check-docs-parity.sh`; kiểm liên kết tương đối trong `docs/`; kiểm giới hạn 800 dòng mỗi file |
| `scripts` | `shellcheck scripts/*.sh policy/hooks/*.sh policy/sync.sh` |
| `required` | Job tổng hợp, luôn chạy |

`check-conformance.sh` không chạy trong CI của workspace vì CI không clone repo con private khác; nó chạy ở máy và là cổng của phase 7.

## Implementation Steps

1. Tạo nhánh `feature/workspace-tooling` từ `develop` (sau khi phase 1 đã merge).
2. Viết `doctor.sh`, rồi `bootstrap.sh`.
3. Viết `check-docs-parity.sh`; chạy trên `docs/` hiện có.
4. Viết `check-conformance.sh` theo bảng; mỗi mục là một hàm, in kết quả từng mục.
5. Viết `lefthook.yml` của workspace mở rộng `policy/lefthook-base.yml`; cập nhật `.gitignore` nếu cần.
6. Viết `ci.yml` và mẫu PR có danh sách kiểm theo CORE-12.
7. Viết `README.md` (dự án là gì, bốn repo, bắt đầu bằng `bootstrap.sh`, nơi tìm luật), `docs/README.md` (mục lục tài liệu) và bản dịch.
8. Chạy `shellcheck`; mở PR vào `develop`; CI xanh; merge.

## Todo

- [ ] Viết `doctor.sh`
- [ ] Viết `bootstrap.sh`
- [ ] Viết `check-docs-parity.sh`
- [ ] Viết `check-conformance.sh` với đủ mười mục
- [ ] Viết `lefthook.yml` của workspace
- [ ] Viết `ci.yml` và mẫu PR
- [ ] Viết `README.md`, `docs/README.md` và bản dịch
- [ ] `shellcheck` sạch, PR vào `develop`, merge

## Success Criteria

- `shellcheck scripts/*.sh` thoát mã 0.
- `bash scripts/doctor.sh` thoát mã 0 trên máy đã cài đủ, và thoát mã 1 kèm tên công cụ khi tạm đổi `PATH` để giấu `tofu`.
- Clone workspace vào một thư mục tạm rồi chạy `bash scripts/bootstrap.sh`: ba repo con xuất hiện ở nhánh `develop`, hook đã cài.
- Sửa thử một ký tự trong `backend/.policy/core.md`: `check-conformance.sh` thoát mã khác 0 và nêu đúng repo cùng mã luật. Hoàn tác thì mục đó đạt lại.
- Sửa thử một file tiếng Anh trong `docs/` mà không cập nhật bản dịch: `check-docs-parity.sh` thoát mã khác 0.
- Job `required` của workspace xanh trên PR.

## Risk Assessment

| Rủi ro | Dấu hiệu | Xử lý |
|---|---|---|
| Phase 3, 4, 5 chưa xong khi viết script | Một số mục kiểm chưa có gì để kiểm | Viết script theo hợp đồng trong bảng; phase 7 chạy lần đầy đủ |
| Script phụ thuộc lệnh khác nhau giữa macOS và Linux | `sha256sum` không có trên macOS | Dùng `shasum -a 256`, có sẵn trên cả hai |
| Đường dẫn file ở repo con khác bảng trên | Mục kiểm báo thiếu file dù file có ở chỗ khác | Bảng này là hợp đồng; repo con sửa cho khớp, hoặc đổi bảng qua điều phối viên |
