---
source: AGENTS.md
source_sha256: 9a6fdb271e7ad0c78a8e49265c24539ae7311f3b556d8d3015e9c792c7a38e0d
---
# Workspace AriadnevFeed

AriadnevFeed là một feed công khai, song ngữ Việt/Anh, dành cho dev tại `feed.ariadnev.com`. Sản phẩm nằm trong bốn repo git. Repo này là workspace: nó chứa bộ luật, gói policy dùng chung, các plan và công cụ liên repo. AI agent viết code; chủ dự án review.

## Bản đồ repo

| Đường dẫn | Là gì |
|---|---|
| `AGENTS.md`, `CLAUDE.md` | Hướng dẫn cho agent (file này; `CLAUDE.md` import nó) |
| `docs/rules/` | Bộ luật, bản gốc tiếng Anh. Bắt đầu ở `00-core.md` |
| `docs/vi/` | Bản dịch tiếng Việt của mọi thứ dưới `docs/` và của `README.md`, `AGENTS.md` ở gốc (`docs/vi/_root/`) |
| `docs/adr/`, `docs/roadmap/`, `docs/architecture/` | Quyết định, các giai đoạn, mô tả hệ thống |
| `policy/` | Nguồn của gói policy dùng chung; `policy/sync.sh` dựng `.policy/` |
| `.policy/` | Gói được sinh ra. Không bao giờ sửa tay |
| `.github/workflows/policy.yml` | Workflow policy dùng lại mà mọi repo đều gọi |
| `plans/` | Plan và báo cáo (bản ghi có trạng thái, không phải tài liệu dài hạn) |
| `backend/`, `frontend/`, `infra/` | Các repo anh em được clone vào đây, mỗi cái là một repo git riêng, repo này bỏ qua |

## Đọc trước khi đổi bất cứ thứ gì

1. File này.
2. `.policy/core.md` (đủ mười sáu luật lõi bên dưới).
3. Các file chuyên đề trong `docs/rules/` mà nhiệm vụ của bạn chạm tới (bản giao việc nêu tên chúng).
4. `docs/rules/enforcement-matrix.md` để biết cơ chế nào kiểm luật nào.

## Luật lõi

Toàn văn, lý do và cơ chế nằm ở `docs/rules/00-core.md`.

- CORE-01 Giấy phép hai tầng: dễ dãi cho thư viện liên kết, mọi giấy phép OSI cho công cụ độc lập, không bao giờ thương mại, BSL, SSPL hay phi thương mại. Tên gói bị cấm thì cấm ở mọi phiên bản.
- CORE-02 Tên nhánh theo GitFlow; kebab-case sau tiền tố; PR vào `main` chỉ đi từ `release/*` hoặc `hotfix/*`.
- CORE-03 Conventional Commits và tiêu đề PR, bằng tiếng Anh, không nhắc tới công cụ AI.
- CORE-04 Không push thẳng vào `main` hay `develop`. Squash vào `develop`; merge commit vào `main`; merge ngược bằng merge commit.
- CORE-05 Chỉ merge vào `main` sau khi chủ dự án đồng ý trong phiên; dán câu đồng ý vào PR.
- CORE-06 Không secret, file dotenv, khoá riêng hay dữ liệu cá nhân. Tài liệu ghi tên biến, không ghi giá trị.
- CORE-07 Code, comment, commit bằng tiếng Anh. Tài liệu là bản gốc tiếng Anh cộng bản dịch tiếng Việt; tiếng Anh có hiệu lực.
- CORE-08 Không mã plan, số phase hay mã luật trong tên file code, tên test, comment, tên migration hay commit.
- CORE-09 Ghim phiên bản chính xác, kể cả công cụ và trình quản lý gói. Đọc tài liệu hiện hành trước khi thêm hoặc nâng phụ thuộc. Đọc và ghi checksum mọi script tải về trước khi chạy.
- CORE-10 Không TODO, mã giữ chỗ, dữ liệu giả hay mock chỉ để qua một bước kiểm tra.
- CORE-11 Chỉ đổi file trong phạm vi nhiệm vụ. Đổi hợp đồng liên repo theo `docs/rules/api-contract.md`.
- CORE-12 Xong = kiểm tra local xanh, CI xanh, tài liệu bị ảnh hưởng cập nhật cả hai ngôn ngữ.
- CORE-13 Không bao giờ tắt, bỏ qua hay nới một bước kiểm tra. Ngoại lệ cần ADR được chủ dự án duyệt.
- CORE-14 Ghim mọi GitHub Action bằng SHA commit đầy đủ.
- CORE-15 `.policy/` chỉ đến từ `policy/sync.sh`; không bao giờ sửa tay.
- CORE-16 Giữ CI trong hợp đồng CI: một job `policy` gọi workflow dùng chung theo SHA đã ghim, và một job `required` gom mọi job khác. Sửa một workflow đã tồn tại hoặc ruleset cần chủ dự án đồng ý.

## Luật chuyên đề

| File | Nhóm | Phạm vi |
|---|---|---|
| `git-workflow.md` | GIT | Vòng đời nhánh, phiên bản, changelog, hợp đồng CI, quy trình gói policy |
| `backend-architecture.md` | BE | Tầng, host, module, dispatcher và outbox |
| `api-contract.md` | API | `/v1`, HAL-FORMS, lỗi, phân trang, OpenAPI, quy trình đổi |
| `data-and-messaging.md` | DATA | Schema, UUID v7, migration, outbox, inbox, proto |
| `frontend.md` | FE | TanStack Start, BFF, client sinh tự động, token, chuyển động |
| `testing.md` | TEST | Sáu lớp test và nơi chạy chúng |
| `security.md` | SEC | Secret, khoá người dùng, SSRF, cookie, đồng ý, token IaC |
| `observability.md` | OBS | OTLP, logging, health check, tên span |
| `dependencies-and-licences.md` | DEP | Danh sách giấy phép, ghim, phiên bản công cụ |
| `documentation.md` | DOC | Cấu trúc docs, đầu bản dịch, khi nào cần ADR |
| `agent-workflow.md` | AGENT | Skill, báo cáo, phạm vi, giới hạn của hook |

## Trước khi kết thúc

Chạy những gì áp dụng cho thay đổi của bạn, và sửa lỗi nếu có; không bao giờ làm yếu một bước kiểm tra.

```bash
bash .policy/check-docs-parity.sh .          # bản dịch có đủ và còn mới
lefthook run pre-commit                      # quét secret trên file staged
shellcheck policy/*.sh policy/hooks/*.sh policy/hooks/pre-push/*.sh scripts/*.sh   # nguồn shell
bash scripts/doctor.sh                       # công cụ và checkout mà workspace cần
bash scripts/check-conformance.sh            # tuân thủ từng luật của cả bốn repo
bash scripts/check-docs.sh                   # liên kết và độ dài tài liệu
```

Sau khi đổi một hook của policy hoặc `scripts/check-conformance.sh`, chạy thêm `bash scripts/test-policy-hooks.sh` và `bash scripts/test-conformance-rulesets.sh`.

Sau khi đổi dưới `policy/` hoặc `docs/rules/00-core.md`: commit, chạy `bash policy/sync.sh .`, rồi cập nhật `POLICY_BUNDLE_SHA256` trong `.github/workflows/policy.yml` (xem GIT-06).

## Skill

| Việc | Skill |
|---|---|
| Worktree cho việc song song | `ak-worktree` |
| Tài liệu, `AGENTS.md`, `CLAUDE.md` | `ak-docs`, `ak-folder-context` |
| Phiên bản thư viện hay công cụ hiện hành | `ak-docs-seeker` (luôn dùng trước khi ghim) |
| Lỗi chưa rõ nguyên nhân | `ak-debug` (luôn dùng trước khi sửa) |
| Review trước khi merge | `ak-code-review` |
| Commit, push, PR | `ak-git`, `ak-github` |
| Secret, hook, bảo mật | `ak-security`, `ak-vault` |

Bản đồ đầy đủ hơn: `docs/rules/agent-workflow.md`.

## Khi bị chặn

Dừng lại và báo cáo đã thử gì, hỏng ở đâu và cần gì. Không tìm đường vòng qua một luật, một điều kiện tiên quyết còn thiếu hay một bước kiểm bị đỏ (AGENT-03). Báo các cải tiến ngoài nhiệm vụ dưới dạng gợi ý; đừng tự làm (AGENT-04).

## Giới hạn của công cụ

Hook của Claude Code trong `.claude/settings.json` hỏi hoặc từ chối các lệnh rủi ro, nhưng chỉ trong Claude Code. Công cụ khác bị ràng buộc bởi hook git, CI và cổng tuân thủ. Cài hook một lần bằng `lefthook install`.
