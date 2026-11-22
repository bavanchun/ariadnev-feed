---
phase: 4
title: "Phase 4: Frontend scaffold"
status: complete
priority: P1
effort: 1.5d
dependencies: [1]
---

# Phase 4: Frontend scaffold

## Overview

Dựng khung TanStack Start chạy trên Cloudflare Workers với lint, typecheck, test, CI và đường ống sinh client từ OpenAPI. Chỉ có một trang trạng thái; không component, không token thiết kế, vì thiết kế do các prototype ở Giai đoạn 1B quyết định.

## Context

- Repo: `frontend/` (GitHub `bavanchun/ariadnev-feed-frontend`). Sở hữu toàn bộ thư mục này.
- Chạy song song với phase 3, 5, 6. Hợp đồng API ban đầu lấy từ `.policy/contracts/openapi-seed-v1.json`; phase 7 chạy `api:sync` để thay bằng file do backend sinh.
- Điều kiện trước: phase 1 đã merge và điều phối viên đã cho `POLICY_SHA`.
- Luật áp dụng: `core.md`, `frontend.md`, `api-contract.md`, `testing.md`, `security.md`, `dependencies-and-licences.md`.

## Skills

`ak-docs-seeker` (bắt buộc trước khi ghim mỗi gói), `ak-tanstack` (TanStack Start, router, server function), `ak-frontend-development`, `ak-ui-styling` (chỉ để nối Tailwind v4, chưa cài component), `ak-web-testing` (Vitest, Playwright), `ak-react-best-practices`, `ak-agent-browser` (mở trang trạng thái để kiểm), `ak-folder-context`, `ak-debug` rồi `ak-fix` khi có lỗi, `ak-git`.

## Pinned versions

Kiểm chứng ngày 2026-11-22. Worker tra lại và ghi sai khác vào PR. Mọi phiên bản, kể cả công cụ khởi tạo và pnpm, được ghi vào PR trước khi chạy lệnh (CORE-09).

| Thành phần | Phiên bản |
|---|---|
| Node | 24 (tối thiểu 22.18 do Orval), ghim bằng `.nvmrc` và `engines` |
| pnpm | 12.21.0, ghim bằng `packageManager` |
| create-cloudflare | 2.75.0 |
| @tanstack/react-start, @tanstack/react-router | cùng một phiên bản chính xác, từ 1.169.7 trở lên |
| react, react-dom | 19.3.1 |
| vite | 8.3.8 |
| @cloudflare/vite-plugin, wrangler | 1.70.1, 4.166.0 |
| typescript | 7.0.2 |
| @biomejs/biome | 2.6.8 |
| vitest | 5.1.1 |
| @playwright/test | 1.65.1 |
| tailwindcss, @tailwindcss/vite | 4.3.5 |
| orval | 8.49.0 |
| @inlang/paraglide-js | 3.2.2 |

Chưa cài ở phase này: shadcn/ui, Motion, react-grid-layout, Serwist. Chúng thuộc Giai đoạn 1B và 3.

## Architecture

```
frontend/
  package.json  pnpm-lock.yaml  pnpm-workspace.yaml  .nvmrc
  vite.config.ts  wrangler.jsonc  tsconfig.json  biome.json  orval.config.ts
  openapi/v1.json                 bản chép hợp đồng
  openapi/SOURCE                  nguồn (seed hoặc backend), commit backend, SHA-256 của v1.json
  src/
    routes/                       route theo file; chỉ có route gốc và trang trạng thái
    lib/api/generated/            client và schema Zod do Orval sinh, không sửa tay
    i18n/                         message Paraglide, hai locale vi và en
    styles/app.css                chỉ có @import "tailwindcss"
  prototypes/                     nơi đặt prototype HTML; cấm import từ src/
  scripts/api-sync.sh  scripts/check-packages.sh
  tests/unit/  tests/e2e/
  .policy/  .github/  .claude/settings.json  lefthook.yml  cliff.toml
  AGENTS.md  CLAUDE.md  README.md  docs/vi/_root/
```

Trang trạng thái hiển thị tên ứng dụng, phiên bản build, locale hiện tại và nút đổi ngôn ngữ, render phía server. Mọi chuỗi lấy từ message Paraglide. Thư mục cho server function của BFF và lớp bọc quanh client được tạo ở Giai đoạn 3, khi có nơi dùng tới.

## What the scaffold contains

| Hạng mục | Nội dung |
|---|---|
| Khởi tạo | `pnpm create cloudflare@2.75.0` với `--framework=tanstack-start`, rồi chỉnh theo cây thư mục |
| TypeScript | `strict`; `tsc --noEmit` là bước typecheck |
| Biome | Lint và format; bật domain `react`, `project`, `types`; loại `src/lib/api/generated/**` khỏi lint và format |
| Cấm import từ `prototypes/` | Thử bằng luật giới hạn import của Biome [UNVERIFIED: chưa xác nhận luật này khớp được đường dẫn tương đối]; nếu không được thì viết một test Vitest quét câu lệnh import trong `src/` |
| Cấm sửa tay client đã sinh | Không dựa vào Biome. Job `contract` sinh lại client và so `git diff` |
| Orval | Sinh client `fetch` và schema Zod từ `openapi/v1.json` vào `lib/api/generated/`; không sinh hook React Query |
| `scripts/api-sync.sh` | `git -C ../backend fetch origin`, rồi đọc `origin/develop:api/openapi/v1.json` bằng `git show` (không đọc cây làm việc của backend); ghi vào `openapi/v1.json`; cập nhật `openapi/SOURCE` với nguồn `backend`, SHA commit và SHA-256; sinh lại client |
| i18n | Paraglide với chiến lược `cookie`, `preferredLanguage`, `baseLocale`; hai file message `vi` và `en` |
| Test đơn vị | Hàm chọn locale từ cookie và từ header ngôn ngữ |
| Test e2e | Playwright trên bản build: trang trạng thái trả 200, HTML phía server đã chứa nội dung, đổi locale đổi được chữ |
| Kiểm gói | `scripts/check-packages.sh`: đỏ nếu cây phụ thuộc đã resolve có tên gói trong mục npm của `.policy/packages-denied.txt`; đối chiếu giấy phép với `.policy/licences-allowed.txt` bằng đầu ra JSON của lệnh liệt kê giấy phép của pnpm [UNVERIFIED: tra cú pháp bằng `ak-docs-seeker`] |
| Bảo mật | `wrangler.jsonc` không chứa giá trị secret; không biến môi trường nào lộ ra trình duyệt mang secret |

## CI

`.github/workflows/ci.yml` theo hợp đồng CI của phase 1: chạy trên `pull_request` và `push` cho `develop` và `main`, `permissions: {}` ở cấp workflow, action ghim SHA.

| Job | Việc |
|---|---|
| `policy` | Gọi workflow dùng chung của workspace tại `POLICY_SHA` |
| `verify` | `pnpm install --frozen-lockfile`, `biome ci`, `tsc --noEmit`, `vitest run`, `vite build` |
| `contract` | Kiểm SHA-256 trong `openapi/SOURCE` khớp `openapi/v1.json`; chạy Orval rồi `git diff --exit-code src/lib/api/generated` |
| `e2e` | Playwright (chỉ Chromium) trên bản build |
| `licences` | `scripts/check-packages.sh` |
| `required` | Luôn chạy; đỏ trừ khi mọi job trên có kết quả `success` |

## Implementation Steps

1. Tạo worktree của workspace tại `POLICY_SHA` trong một thư mục tạm và chạy `bash <thư mục tạm>/policy/sync.sh /Users/vchun/Codes/My-projects/AriadnevFeed/frontend`. Tạo nhánh `feature/app-scaffold` từ `develop`.
2. Ghi phiên bản `create-cloudflare` và pnpm vào PR, rồi khởi tạo; đưa file vào đúng cây thư mục; ghim phiên bản chính xác. Trong `pnpm-workspace.yaml` chỉ cho phép script build của `esbuild` và `workerd`.
3. Thử chuỗi công cụ với TypeScript 7: sinh route, Paraglide, Orval, Vitest, build. Nếu một công cụ cần API của trình biên dịch thì thêm alias `@typescript/typescript6` cho riêng công cụ đó; ghi kết quả vào PR để phase 2 cập nhật ADR 0015.
4. Quyết định `nodejs_compat`: chạy middleware của Paraglide trên Workers khi tắt cờ; chỉ bật nếu bắt buộc, ghi lý do vào `README.md`.
5. Cấu hình Biome; thử luật giới hạn import, dùng phương án test Vitest nếu luật không đáp ứng.
6. Chép `.policy/contracts/openapi-seed-v1.json` vào `openapi/v1.json`; ghi `openapi/SOURCE` với nguồn `seed`; cấu hình Orval; sinh client; viết `scripts/api-sync.sh`.
7. Cấu hình Paraglide, viết trang trạng thái và nút đổi ngôn ngữ.
8. Viết test đơn vị và e2e.
9. Viết `scripts/check-packages.sh`.
10. Viết `lefthook.yml` (mở rộng `.policy/lefthook-base.yml`, thêm `biome check` trên file staged), `cliff.toml`, `.claude/settings.json` nối `.policy/hooks/agent-guard.sh`, `ci.yml`, mẫu PR.
11. Viết `AGENTS.md`, `CLAUDE.md`, `README.md` và bản dịch; `prototypes/` có file hướng dẫn quy ước. Chạy `bash .policy/check-docs-parity.sh .` và `bash .policy/hooks/check-ci-contract.sh .github/workflows/ci.yml node`.
12. Mở PR vào `develop`; CI xanh; merge bằng squash.

## Todo

- [x] Nhận `.policy/` từ `POLICY_SHA` và tạo nhánh làm việc
- [x] Khởi tạo TanStack Start cho Workers với công cụ đã ghim
- [x] Thử chuỗi công cụ với TypeScript 7 và ghi kết quả
- [x] Quyết định `nodejs_compat` có bằng chứng
- [x] Cấu hình Biome và cơ chế cấm import từ `prototypes/`
- [x] Cấu hình Orval, sinh client, viết `api-sync.sh` và `SOURCE`
- [x] Cấu hình Paraglide và viết trang trạng thái
- [x] Viết test đơn vị và e2e
- [x] Viết `check-packages.sh`
- [x] Viết hook, git-cliff, `.claude/settings.json`, CI đạt hợp đồng CI
- [x] Viết `AGENTS.md`, `CLAUDE.md`, `README.md` và bản dịch
- [x] PR vào `develop`, CI xanh, merge

## Success Criteria

- `pnpm install --frozen-lockfile && pnpm biome ci && pnpm tsc --noEmit && pnpm vitest run && pnpm build` thoát mã 0.
- `pnpm playwright test` xanh trên bản build.
- Tắt JavaScript trong trình duyệt, trang trạng thái vẫn hiện đủ nội dung.
- Chạy Orval rồi `git diff --exit-code src/lib/api/generated` không có khác biệt; sửa tay một file trong đó thì job `contract` đỏ.
- Thêm thử `import` từ `prototypes/` vào một file trong `src/` thì cơ chế đã chọn ở bước 5 đỏ.
- Không file nào trong `src/routes` chứa chuỗi giao diện ghi cứng.
- `shasum -a 256 openapi/v1.json` khớp giá trị trong `openapi/SOURCE`.
- `bash .policy/hooks/check-ci-contract.sh .github/workflows/ci.yml node` thoát mã 0 và job `required` xanh trên PR.

## Risk Assessment

| Giả định | Dấu hiệu sai | Xử lý |
|---|---|---|
| Chuỗi công cụ chạy với TypeScript 7 | Lỗi thiếu API trình biên dịch khi sinh route hoặc chạy Orval | Alias `@typescript/typescript6` cho công cụ đó; nếu quá ba công cụ cần alias thì lùi hẳn về TypeScript 6 và ghi ADR |
| Paraglide chạy trên Workers khi tắt `nodejs_compat` | Lỗi `AsyncLocalStorage` | Bật cờ, ghi lý do |
| Orval đọc được OpenAPI 3.1 do .NET sinh | Sinh thiếu kiểu hoặc lỗi khi phase 7 đồng bộ | Phương án lùi: openapi-typescript kèm openapi-fetch với alias TypeScript 6 |
| Client sinh từ hợp đồng mầm gần với client sinh từ tài liệu backend | Tên kiểu đổi sau `api:sync` | Bình thường: trang trạng thái không dùng client; phase 7 commit client mới trong PR đồng bộ |
| Script cài của gói phụ thuộc an toàn | pnpm báo một gói khác đòi chạy script build | Không thêm vào danh sách cho phép; dừng và báo |
