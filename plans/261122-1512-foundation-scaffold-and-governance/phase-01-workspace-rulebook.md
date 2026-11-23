---
phase: 1
title: "Phase 1: Workspace rulebook and shared policy assets"
status: complete
priority: P1
effort: 2d
dependencies: []
---

# Phase 1: Workspace rulebook and shared policy assets

## Overview

Viết bộ luật có mã định danh và đóng gói các tài sản cưỡng chế dùng chung (hook, workflow, danh sách cấm, hợp đồng API mầm) thành một gói mà cả bốn repo nhận về nguyên vẹn. Phase này phải merge vào `develop` của workspace trước khi phase 3, 4, 5, 6 bắt đầu.

## Context

- Repo: workspace. Làm trong một git worktree riêng (xem "Working tree"), không làm trong thư mục gốc `/Users/vchun/Codes/My-projects/AriadnevFeed`.
- Chạy song song với phase 2; hai phase không chung file nào.
- Các file Markdown ở gốc repo (`AGENTS.md`, `CLAUDE.md`) nằm ngoài `plans/` và `docs/`. Chủ dự án duyệt plan này chính là yêu cầu tạo các file đó.

## Working tree

Phase 1, 2 và 6 cùng thuộc repo workspace và có thể chạy cùng lúc, nên mỗi phase dùng một worktree riêng tạo bằng `ak-worktree` từ `origin/develop`. Thư mục gốc luôn ở nhánh `develop`, không ai checkout nhánh khác tại đó.

## Skills

`ak-worktree` (tạo worktree), `ak-docs` (viết `AGENTS.md`, `CLAUDE.md` và tài liệu luật), `ak-folder-context`, `ak-github` (quyền truy cập workflow), `ak-security` (cấu hình quét secret, rà hook), `ak-git`, `ak-docs-seeker` (tra phiên bản công cụ trước khi ghim).

## Requirements

- [x] Mỗi luật có bốn phần: mã, phát biểu một câu dạng mệnh lệnh, lý do, cơ chế cưỡng chế.
- [x] Bản gốc tiếng Anh ở `docs/rules/`; bản dịch tiếng Việt ở `docs/vi/rules/` cùng tên file, đầu file ghi `source` và `source_sha256`.
- [x] `AGENTS.md` dưới 200 dòng, liệt kê đủ mười sáu luật CORE; `CLAUDE.md` có dòng đầu là `@AGENTS.md`.
- [x] Mọi luật cứng trỏ tới một cơ chế máy kiểm được. Luật chỉ kiểm bằng review phải ghi rõ vì sao chưa tự động hoá được.
- [x] Mã luật chỉ xuất hiện trong tài liệu và thông báo lỗi của công cụ, không xuất hiện trong tên file code, tên test, comment code hay commit.

## Rule catalogue

Định dạng mã: `<NHÓM>-<số hai chữ số>`.

**`docs/rules/00-core.md`** (đi vào gói policy với tên `core.md`)

| Mã | Luật |
|---|---|
| CORE-01 | Giấy phép hai tầng. Thư viện liên kết vào code: MIT, Apache-2.0, BSD, ISC, PostgreSQL, MPL-2.0. Dịch vụ và công cụ chạy độc lập, không sửa mã: mọi giấy phép được OSI công nhận. Cấm ở cả hai tầng: thương mại, BSL, SSPL, RSAL, SSAL, giấy phép chỉ cho dùng phi thương mại. Gói có tên trong danh sách cấm bị cấm ở mọi phiên bản. |
| CORE-02 | Nhánh theo GitFlow: `main`, `develop`, `feature/*`, `bugfix/*`, `chore/*`, `docs/*`, `release/x.y.z`, `hotfix/x.y.z`. Phần sau tiền tố viết kebab-case. PR vào `main` chỉ đi từ `release/*` hoặc `hotfix/*`. |
| CORE-03 | Commit và tiêu đề PR theo Conventional Commits, viết tiếng Anh, không nhắc tới công cụ AI. |
| CORE-04 | Không push thẳng vào `main` và `develop`. Nhánh làm việc vào `develop` bằng squash merge. `release/*` và `hotfix/*` vào `main` bằng merge commit. Merge ngược `main` về `develop` bằng merge commit, không squash. |
| CORE-05 | Merge vào `main` chỉ sau khi chủ dự án đồng ý trong phiên làm việc; ghi câu đồng ý vào mô tả PR. |
| CORE-06 | Không commit secret, file dotenv, khoá riêng, dữ liệu cá nhân. Tài liệu chỉ ghi tên biến. |
| CORE-07 | Code, comment, commit viết tiếng Anh. Tài liệu có bản gốc tiếng Anh và bản dịch tiếng Việt; khi lệch nhau bản tiếng Anh có hiệu lực. |
| CORE-08 | Không đưa mã plan, số phase, mã luật vào tên file code, tên test, comment code, tên migration hay commit. |
| CORE-09 | Ghim phiên bản chính xác, kể cả công cụ khởi tạo và trình quản lý gói. Trước khi thêm hoặc nâng một phụ thuộc phải tra tài liệu hiện hành và kiểm theo CORE-01. Script cài đặt tải từ mạng phải được lưu lại, đọc, và ghi checksum trước khi chạy. |
| CORE-10 | Không thêm TODO, mã giữ chỗ, dữ liệu giả hay mock chỉ để qua một bước kiểm tra. |
| CORE-11 | Chỉ sửa file thuộc phạm vi nhiệm vụ. Thay đổi hợp đồng giữa các repo đi theo quy trình ở `api-contract.md`. |
| CORE-12 | Xong việc nghĩa là: kiểm tra local xanh, CI xanh, tài liệu bị ảnh hưởng đã cập nhật cả hai ngôn ngữ. |
| CORE-13 | Không tắt, bỏ qua hay nới một bước kiểm tra để cho qua. Ngoại lệ cần một ADR được chủ dự án duyệt. |
| CORE-14 | Action trong workflow ghim bằng SHA đầy đủ. |
| CORE-15 | Thư mục `.policy/` chỉ được tạo bằng `policy/sync.sh`. Không sửa tay bất kỳ file nào trong đó. |
| CORE-16 | Workflow CI của mỗi repo giữ đúng hợp đồng CI: có job `policy` gọi workflow dùng chung theo SHA đã ghim, có job `required` gom mọi job khác. Sửa một workflow đã tồn tại hoặc cấu hình ruleset cần chủ dự án đồng ý. |

**Các file chuyên đề** (mỗi file tự đánh số trong nhóm của mình, bắt đầu từ 01):

| File | Nhóm | Nội dung bắt buộc |
|---|---|---|
| `git-workflow.md` | GIT | Vòng đời nhánh theo CORE-02 và CORE-04; số phiên bản lấy từ tên nhánh `release/x.y.z`; changelog sinh bằng git-cliff lúc phát hành; agent được tự merge PR nhánh làm việc vào `develop` khi CI xanh; PR cập nhật phụ thuộc chỉ merge khi chủ dự án đồng ý. |
| `backend-architecture.md` | BE | Hướng phụ thuộc Domain ← Application ← Infrastructure ← host; hai host `Api` và `Ingestion` dùng chung ba tầng, chia thư mục theo module, mỗi host chỉ nạp module mình cần; dispatcher, outbox và consumer tự viết; kiểu sinh từ proto không vào Domain và Application; nullable bật, cảnh báo là lỗi; AppHost dùng `AddDotnetProject`. |
| `api-contract.md` | API | Đường dẫn bắt đầu bằng `/v1`; media type `application/prs.hal-forms+json` và `application/hal+json`; `_links`, `_embedded`, `_templates`; lỗi theo RFC 9457; phân trang cursor; ETag; header giới hạn tần suất; OpenAPI 3.1 sinh lúc build và commit vào repo; quy trình đổi hợp đồng: backend đổi trước, kiểm thay đổi phá vỡ bằng oasdiff, frontend chạy `api:sync` rồi sinh lại client. |
| `data-and-messaging.md` | DATA | Một database; mỗi module một schema Postgres và chỉ module sở hữu được ghi; khoá chính UUID v7 sinh phía ứng dụng; migration EF Core, bảng phân vùng viết bằng SQL trong migration; sao lưu trước khi đổi schema hoặc dữ liệu; sự kiện đi qua outbox trong cùng transaction, consumer idempotent qua inbox; proto có package đánh phiên bản, không tái sử dụng số field. |
| `frontend.md` | FE | TanStack Start, SSR; trình duyệt không gọi backend, chỉ gọi server function (BFF); token không bao giờ xuống trình duyệt; client API chỉ được sinh, không viết tay; không có chuỗi giao diện ghi cứng; token thiết kế chỉ định nghĩa ở một nơi; tôn trọng `prefers-reduced-motion`; prototype nằm trong `prototypes/` và không được import vào `src/`. |
| `testing.md` | TEST | Sáu lớp và nơi chạy: đơn vị, tích hợp bằng Testcontainers, kiến trúc, hợp đồng (backend, mọi PR); e2e bằng Playwright (frontend, mọi PR); tải bằng k6 (backend, ở mỗi cổng phát hành kể từ `v0.1.0`). Không sửa test cho yếu đi; test tích hợp dùng dịch vụ thật trong container. |
| `security.md` | SEC | Quét secret bằng gitleaks ở hook và CI; khoá AI của người dùng mã hoá, không ghi log, không trả lại qua API; URL do người dùng nhập là không tin cậy, chặn địa chỉ nội bộ; cookie phiên `HttpOnly`, `Secure`, `SameSite=Lax`, tiền tố `__Host-`; dữ liệu hành vi chỉ thu khi có bản ghi đồng ý; token dùng cho IaC có phạm vi hẹp nhất và có hạn. |
| `observability.md` | OBS | Trace, metric, log xuất qua OTLP; dùng `ILogger`, không ghi dữ liệu cá nhân hay secret vào log; mỗi dịch vụ có health check; span đặt tên theo quy ước OpenTelemetry. |
| `dependencies-and-licences.md` | DEP | Danh sách cho phép, danh sách cấm theo giấy phép và theo tên gói; Central Package Management, lock file, cấm `VersionOverride`; pnpm ghim bằng `packageManager`; bảng các phụ thuộc không phải gói (ảnh container, công cụ dòng lệnh, provider, action) kèm giấy phép, kiểm bằng review vì không có nguồn giấy phép máy đọc được; Renovate bắt đầu ở Giai đoạn 1A. |
| `documentation.md` | DOC | Cấu trúc `docs/`; quy ước bản dịch: file `docs/<đường dẫn>` có bản dịch ở `docs/vi/<đường dẫn>`, còn `README.md` và `AGENTS.md` ở gốc repo có bản dịch ở `docs/vi/_root/`; `CLAUDE.md` và `.policy/` không dịch; khi nào cần ADR; giới hạn 800 dòng mỗi file. |
| `agent-workflow.md` | AGENT | Việc nào gọi skill `ak-*` nào; thứ tự đọc luật trước khi làm; cách báo cáo khi bị chặn; không tự mở rộng phạm vi; công cụ không có hook của Claude Code vẫn phải theo cùng luật và bị kiểm bằng CI cùng cổng tuân thủ. |
| `enforcement-matrix.md` | (không có) | Một dòng cho mỗi mã luật: cơ chế (hook, CI, test, ruleset, hook của agent, cổng tuân thủ, review), file cấu hình thực hiện, và mức độ: chặn trước, phát hiện sau, hay chỉ review. |

## Shared policy bundle

`policy/` trong workspace là nguồn. `policy/sync.sh <thư-mục-repo-đích>` tạo `<đích>/.policy/` với đúng danh sách file dưới đây và không file nào khác. Cả bốn repo, kể cả workspace, đều nhận gói ở `.policy/`, nên mọi đường dẫn trong hook và workflow giống nhau ở mọi repo.

| File trong `.policy/` | Nguồn trong workspace | Vai trò |
|---|---|---|
| `core.md` | `docs/rules/00-core.md` | Luật lõi |
| `hooks/check-commit-msg.sh` | `policy/hooks/` | Kiểm Conventional Commits; dùng cho hook `commit-msg` và tiêu đề PR |
| `hooks/check-branch-name.sh` | `policy/hooks/` | Nhận `<nhánh nguồn> [<nhánh đích>]`. Đích `develop`: nguồn là nhánh làm việc, `release/*`, `hotfix/*` hoặc `main`. Đích `main`: nguồn phải là `release/x.y.z` hoặc `hotfix/x.y.z` |
| `hooks/check-ci-contract.sh` | `policy/hooks/` | Kiểm hợp đồng CI của một file workflow (xem "CI contract") |
| `hooks/agent-guard.sh` | `policy/hooks/` | Hook `PreToolUse` cho Claude Code (xem "Agent guard") |
| `check-docs-parity.sh` | `policy/` | Nhận `<gốc repo>`; kiểm bản dịch và `source_sha256` cho mọi file dưới `docs/` (trừ `docs/vi/`) và cho `README.md`, `AGENTS.md` ở gốc |
| `lefthook-base.yml` | `policy/` | Hook chung, gọi script qua đường dẫn `.policy/hooks/`: `commit-msg`, `pre-commit` (gitleaks trên phần staged), `pre-push` (tên nhánh, chặn push vào `main` và `develop`) |
| `gitleaks.toml` | `policy/` | Cấu hình quét secret |
| `licences-allowed.txt`, `licences-denied.txt` | `policy/` | Mã SPDX theo hai tầng |
| `packages-denied.txt` | `policy/` | Tên gói bị cấm ở mọi phiên bản, chia mục NuGet và npm: MediatR, MassTransit, AutoMapper, FluentAssertions, SonarAnalyzer.CSharp và các gói cùng họ |
| `ci-required-jobs.txt` | `policy/` | Tên job bắt buộc theo loại repo: `dotnet`, `node`, `opentofu`, `workspace` |
| `contracts/openapi-seed-v1.json` | `policy/contracts/` | Hợp đồng OpenAPI 3.1 mầm, chỉ mô tả `GET /v1` trả tài nguyên gốc HAL-FORMS |
| `repos.txt` | `policy/` | Danh sách repo: tên GitHub, thư mục local, loại |
| `CHECKSUMS` | sinh bởi `sync.sh` | SHA-256 của từng file trên |
| `SOURCE` | sinh bởi `sync.sh` | Phiên bản gói (từ `policy/VERSION`) và mã băm của `CHECKSUMS` |

`sync.sh` từ chối chạy nếu cây làm việc của workspace có thay đổi chưa commit dưới `policy/` hoặc `docs/rules/`. Nó chỉ ghi vào thư mục đích được truyền vào.

**Mã băm gói không tự chứng thực.** `.github/workflows/policy.yml` chứa hằng số `POLICY_BUNDLE_SHA256`. Job `policy` tính lại mã băm của `.policy/` trong repo gọi và so với hằng số này, nên ai sửa `.policy/` rồi sinh lại `CHECKSUMS` vẫn bị đỏ. CI của workspace có bước kiểm hằng số này khớp với gói sinh từ `policy/`.

## Reusable workflow `policy.yml`

Chạy bằng `workflow_call`. Yêu cầu:

- `permissions: {}` ở cấp workflow, cấp quyền theo từng job.
- Tiêu đề PR và tên nhánh đi vào script qua `env:`, không nội suy `${{ }}` trong `run:`.
- Các bước: commit của PR theo CORE-03; tiêu đề PR; tên nhánh nguồn theo nhánh đích (CORE-02); gitleaks; mã băm gói so với `POLICY_BUNDLE_SHA256`; `check-ci-contract.sh` trên workflow của repo gọi; `check-docs-parity.sh`; actionlint; zizmor, đỏ khi có phát hiện từ mức trung bình trở lên.
- Trên sự kiện `push` vào `develop`: đỏ nếu commit mới có hai cha mà cha thứ hai không nằm trong `main` (phát hiện merge commit sai loại theo CORE-04).

## CI contract

`check-ci-contract.sh <file workflow> <loại repo>` đỏ khi một trong các điều sau sai:

- Workflow chạy trên `pull_request` và `push` cho cả `develop` và `main`, không có bộ lọc `paths` ở cấp workflow.
- Có đủ các job liệt kê cho loại repo trong `ci-required-jobs.txt`.
- Job `policy` dùng `bavanchun/ariadnev-feed/.github/workflows/policy.yml@<SHA 40 ký tự>`. Riêng loại `workspace` gọi `./.github/workflows/policy.yml` tại chỗ, vì workflow và gói nằm trong cùng repo.- Job `required` có `if: always()`, phần `needs` chứa mọi job khác trong file, và đỏ trừ khi mọi `needs.*.result` bằng `success`.
- Không job nào ngoài `required` có `if:` ở cấp job.

Script đọc YAML bằng `yq` (giấy phép MIT).

Quy trình đổi luật về sau, ghi trong `git-workflow.md`: sửa `policy/`, chạy `sync.sh` cho workspace và cập nhật `POLICY_BUNDLE_SHA256` trong cùng một PR của workspace; sau khi merge, mỗi repo con mở một PR vừa chạy lại `sync.sh` vừa nâng SHA ghim.

## Agent guard

`hooks/agent-guard.sh` được nối vào `PreToolUse` trong `.claude/settings.json` của từng repo. Nó trả quyết định `ask` (hỏi chủ dự án) cho: `gh pr merge` vào `main`; `gh api` chạm ruleset, bảo vệ nhánh hoặc quyền Actions; `tofu apply` và `tofu destroy`; `gh repo edit`, `delete`, `archive`; sửa một workflow đã tồn tại. Nó trả `deny` cho: push ép; `git push` có đích là `main` hoặc `develop`; bỏ qua hook (`--no-verify`, `LEFTHOOK=0`, `core.hooksPath`); ghi vào `.policy/`.

Hook này chỉ có tác dụng với Claude Code. Giới hạn đó được ghi trong `agent-workflow.md` và ADR 0003.

## Implementation Steps

1. Tạo worktree và nhánh `docs/workspace-rulebook` từ `origin/develop`.
2. Tra phiên bản hiện hành của lefthook, gitleaks, actionlint, zizmor, yq bằng `ak-docs-seeker`; ghi phiên bản và SHA của action vào `dependencies-and-licences.md`.
3. Viết `docs/rules/00-core.md`, rồi mười một file chuyên đề.
4. Viết `enforcement-matrix.md`; đối chiếu để không sót mã luật nào.
5. Viết `AGENTS.md` (bản đồ repo, mười sáu luật CORE, nơi tìm luật, lệnh kiểm tra trước khi kết thúc, bảng skill) và `CLAUDE.md`.
6. Viết các file nguồn trong `policy/`, kể cả `VERSION`, `sync.sh`, bốn script hook và `check-docs-parity.sh`.
7. Viết `.github/workflows/policy.yml`; chạy `policy/sync.sh .` để tạo `.policy/` của workspace; điền `POLICY_BUNDLE_SHA256`.
8. Viết `.claude/settings.json` nối `agent-guard.sh`.
9. Dịch sang tiếng Việt vào `docs/vi/rules/` và `docs/vi/_root/AGENTS.md`, điền `source_sha256`; chạy `bash .policy/check-docs-parity.sh .`.
10. Thiết lập ban đầu, một lần: `gh api -X PUT repos/bavanchun/ariadnev-feed/actions/permissions/access -f access_level=user`. Ghi vào PR rằng phase 5 sẽ tiếp quản thiết lập này trong IaC.
11. Mở PR vào `develop`, tự rà bằng `ak-code-review`, merge bằng squash.
12. Ghi SHA của `develop` sau khi merge vào phần mô tả PR và báo cho điều phối viên: đó là SHA mà phase 3, 4, 5, 6 ghim.

## Todo

- [x] Tạo worktree và nhánh làm việc
- [x] Viết `00-core.md` với đủ CORE-01 đến CORE-16
- [x] Viết mười một file luật chuyên đề
- [x] Viết `enforcement-matrix.md`, không sót mã luật, có cột mức độ
- [x] Viết `AGENTS.md` dưới 200 dòng và `CLAUDE.md`
- [x] Viết nguồn trong `policy/` và `sync.sh`
- [x] Viết bốn script hook và `check-docs-parity.sh`
- [x] Viết `openapi-seed-v1.json`
- [x] Viết `policy.yml` với action ghim SHA và `POLICY_BUNDLE_SHA256`
- [x] Tạo `.policy/` của workspace bằng `sync.sh`
- [x] Viết `.claude/settings.json`
- [x] Dịch tiếng Việt, điền `source_sha256`, kiểm bằng script
- [x] Bật quyền truy cập workflow cho repo cùng chủ
- [x] Merge vào `develop` và báo SHA cho điều phối viên

## Success Criteria

- `grep -c '^| CORE-' docs/rules/00-core.md` trả về 16.
- Mọi mã luật trong `docs/rules/*.md` có đúng một dòng trong `enforcement-matrix.md`.
- `bash policy/hooks/check-commit-msg.sh` chấp nhận `feat(api): add root resource` và từ chối `update stuff`.
- `bash policy/hooks/check-branch-name.sh feature/api-root develop` thoát mã 0; `... my-branch develop` và `... feature/api-root main` thoát mã khác 0; `... main develop` và `... release/0.1.0 main` thoát mã 0.
- Chạy `policy/sync.sh` vào một thư mục tạm: `.policy/` chứa đúng danh sách file trong bảng, không thừa không thiếu.
- Sửa một file trong `.policy/` rồi sinh lại `CHECKSUMS`: mã băm gói khác `POLICY_BUNDLE_SHA256`.
- `bash .policy/check-docs-parity.sh .` thoát mã 0; sửa `AGENTS.md` mà không sửa bản dịch thì thoát mã khác 0.
- `wc -l AGENTS.md` dưới 200; dòng đầu của `CLAUDE.md` là `@AGENTS.md`.
- `actionlint` và `zizmor` không báo lỗi trên `policy.yml`.

## Risk Assessment

| Rủi ro | Dấu hiệu | Xử lý |
|---|---|---|
| Luật viết ra nhưng không cơ chế nào kiểm | Ma trận có nhiều dòng "chỉ review" | Thêm cơ chế hoặc ghi lý do; không để trống |
| Repo con không gọi được workflow dùng chung | CI repo con báo không tìm thấy workflow | Kiểm lại bước 10; nếu GitHub từ chối thì chép job vào từng repo và ghi ADR |
| CI do chính PR định nghĩa | Một PR sửa `ci.yml` để bỏ job đỏ | Không chặn hẳn được trên tài khoản cá nhân dùng chung; giảm bằng hợp đồng CI trong job `policy`, hook của agent, cổng tuân thủ; ghi rủi ro còn lại vào ADR 0003 |
| Hook của agent hỏi quá nhiều làm kẹt việc tự động | Worker dừng chờ ở các bước tạo file mới | Hook chỉ hỏi khi sửa workflow đã tồn tại, không hỏi khi tạo mới |
