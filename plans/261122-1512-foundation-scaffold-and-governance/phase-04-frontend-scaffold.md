---
phase: 4
title: "Phase 4: Frontend scaffold"
status: todo
priority: P1
effort: 1.5d
dependencies: [1]
---

# Phase 4: Frontend scaffold

## Overview

Dựng khung TanStack Start chạy trên Cloudflare Workers với lint, typecheck, test, CI và đường ống sinh client từ OpenAPI. Chỉ có một trang trạng thái; không component, không token thiết kế, vì thiết kế do các prototype ở Giai đoạn 1B quyết định.

## Context

- Repo: `frontend/` (GitHub `bavanchun/ariadnev-feed-frontend`). Sở hữu toàn bộ thư mục này.
- Chạy song song với phase 3, 5, 6. Hợp đồng API lấy từ `.policy/contracts/openapi-seed-v1.json`; phase 7 thay bằng file do backend sinh.
- Điều kiện trước: phase 1 đã merge.
- Luật áp dụng: `00-core.md`, `frontend.md`, `api-contract.md`, `testing.md`, `security.md`, `dependencies-and-licences.md`.

## Skills

`ak-docs-seeker` (bắt buộc trước khi ghim mỗi gói), `ak-tanstack` (TanStack Start, router, server function), `ak-frontend-development` (cấu trúc React và TypeScript), `ak-ui-styling` (chỉ để nối Tailwind v4, chưa cài component), `ak-web-testing` (Vitest, Playwright), `ak-react-best-practices`, `ak-agent-browser` (mở trang trạng thái để kiểm), `ak-folder-context`, `ak-debug` rồi `ak-fix` khi có lỗi, `ak-git`.

## Pinned versions

Kiểm chứng ngày 2026-11-22. Worker tra lại và ghi sai khác vào PR.

| Thành phần | Phiên bản |
|---|---|
| Node | 24 (tối thiểu 22.18 do Orval), ghim bằng `.nvmrc` và `engines` |
| pnpm | ghim bằng `packageManager`; dùng bản 12.x mới nhất tại thời điểm làm |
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
  openapi/v1.json                 bản chép hợp đồng, kèm openapi/SOURCE ghi nguồn và checksum
  src/
    routes/                       route theo file; chỉ có __root và trang trạng thái
    server/                       server function và middleware của BFF
    lib/api/generated/            client và schema Zod do Orval sinh, không sửa tay
    lib/api/                      lớp bọc mỏng viết tay quanh client đã sinh
    i18n/                         message Paraglide, hai locale vi và en
    styles/app.css                chỉ có @import "tailwindcss"
  prototypes/                     nơi đặt prototype HTML; cấm import từ src/
  tests/unit/  tests/e2e/
  .policy/  .github/  lefthook.yml  GitVersion.yml  cliff.toml  renovate.json
  AGENTS.md  CLAUDE.md  README.md  docs/vi/_root/
```

Trang trạng thái hiển thị tên ứng dụng, phiên bản build, locale hiện tại và nút đổi ngôn ngữ, render phía server. Mọi chuỗi lấy từ message Paraglide.

## What the scaffold contains

| Hạng mục | Nội dung |
|---|---|
| Khởi tạo | `pnpm create cloudflare@latest` với `--framework=tanstack-start`, rồi chỉnh theo cây thư mục |
| TypeScript | `strict`, không `any` ngầm; `tsc --noEmit` là bước typecheck |
| Biome | Lint và format; bật domain `react`, `project`, `types`; cấm import từ `prototypes/` vào `src/` và cấm sửa tay `lib/api/generated/` bằng luật giới hạn import |
| Orval | Sinh client `fetch` và schema Zod từ `openapi/v1.json` vào `lib/api/generated/`; không sinh hook React Query |
| Lệnh `api:sync` | Chép `../backend/api/openapi/v1.json` vào `openapi/v1.json`, ghi commit nguồn và checksum vào `openapi/SOURCE`, rồi sinh lại client |
| i18n | Paraglide với chiến lược `cookie`, `preferredLanguage`, `baseLocale`; hai file message `vi` và `en` |
| Test đơn vị | Lớp bọc API gọi client đã sinh với `fetch` giả lập tại chỗ và trả đúng kiểu; hàm chọn locale |
| Test e2e | Playwright trên bản build: trang trạng thái trả 200, HTML phía server đã chứa nội dung, đổi locale đổi được chữ |
| Bảo mật | Không biến môi trường nào có tiền tố lộ ra trình duyệt mang secret; `wrangler.jsonc` không chứa giá trị secret |

BFF gọi backend thật, phiên đăng nhập, PWA và design system không thuộc phase này.

## CI

`.github/workflows/ci.yml` chạy trên PR vào `develop` và `main`, action ghim SHA:

| Job | Việc |
|---|---|
| `policy` | Gọi workflow tái sử dụng của workspace |
| `verify` | `pnpm install --frozen-lockfile`, `biome ci`, `tsc --noEmit`, `vitest run`, `vite build` |
| `contract` | Chạy Orval rồi `git diff --exit-code src/lib/api/generated`; kiểm checksum trong `openapi/SOURCE` |
| `e2e` | Playwright (chỉ Chromium) trên bản build |
| `licences` | Đối chiếu giấy phép gói npm với `.policy/licences-allowed.txt` |
| `required` | Job tổng hợp, luôn chạy; status check duy nhất mà ruleset yêu cầu |

## Implementation Steps

1. Chạy `bash ../policy/sync.sh frontend`; tạo nhánh `feature/app-scaffold` từ `develop`.
2. Khởi tạo bằng `create-cloudflare`; đưa file vào đúng cây thư mục; ghim phiên bản chính xác.
3. Thử chuỗi công cụ với TypeScript 7: sinh route, Paraglide, Orval, Vitest, build. Nếu một công cụ cần API của trình biên dịch thì thêm alias `@typescript/typescript6` cho riêng công cụ đó và ghi vào ADR 0015.
4. Quyết định `nodejs_compat`: chạy middleware của Paraglide trên Workers khi tắt cờ; chỉ bật nếu bắt buộc, ghi lý do vào `README.md`.
5. Cấu hình Biome, kể cả hai luật giới hạn import.
6. Chép hợp đồng mầm vào `openapi/v1.json`, cấu hình Orval, sinh client, viết lớp bọc và lệnh `api:sync`.
7. Cấu hình Paraglide, viết trang trạng thái và nút đổi ngôn ngữ.
8. Viết test đơn vị và e2e.
9. Chọn công cụ kiểm giấy phép npm bằng `ak-docs-seeker`, chỉ nhận công cụ đạt CORE-01. [UNVERIFIED: chưa chọn công cụ]
10. Viết `lefthook.yml` (thêm `biome check` trên file staged), `GitVersion.yml`, `cliff.toml`, `renovate.json`, `ci.yml`, mẫu PR.
11. Viết `AGENTS.md`, `CLAUDE.md`, `README.md` và bản dịch; `prototypes/` có file hướng dẫn quy ước.
12. Mở PR vào `develop`; CI xanh; merge bằng squash.

## Todo

- [ ] Nhận `.policy/` và tạo nhánh làm việc
- [ ] Khởi tạo TanStack Start cho Workers, ghim phiên bản
- [ ] Thử chuỗi công cụ với TypeScript 7 và ghi kết quả
- [ ] Quyết định `nodejs_compat` có bằng chứng
- [ ] Cấu hình Biome với luật giới hạn import
- [ ] Cấu hình Orval, sinh client, viết `api:sync`
- [ ] Cấu hình Paraglide và viết trang trạng thái
- [ ] Viết test đơn vị và e2e
- [ ] Chọn công cụ kiểm giấy phép npm
- [ ] Viết hook, GitVersion, git-cliff, Renovate, CI
- [ ] Viết `AGENTS.md`, `CLAUDE.md`, `README.md` và bản dịch
- [ ] PR vào `develop`, CI xanh, merge

## Success Criteria

- `pnpm install --frozen-lockfile && pnpm biome ci && pnpm tsc --noEmit && pnpm vitest run && pnpm build` thoát mã 0.
- `pnpm playwright test` xanh trên bản build.
- Tắt JavaScript trong trình duyệt, trang trạng thái vẫn hiện đủ nội dung.
- Chạy Orval rồi `git diff --exit-code src/lib/api/generated` không có khác biệt.
- Thêm thử `import` từ `prototypes/` vào một file trong `src/` thì `biome ci` đỏ.
- `grep -rn 'dangerouslySetInnerHTML' src` không có kết quả.
- Không file nào trong `src/routes` chứa chuỗi giao diện ghi cứng: mọi chữ hiển thị đi qua message.
- Job `required` xanh trên PR.

## Risk Assessment

| Giả định | Dấu hiệu sai | Xử lý |
|---|---|---|
| Chuỗi công cụ chạy với TypeScript 7 | Lỗi thiếu API trình biên dịch khi sinh route hoặc chạy Orval | Alias `@typescript/typescript6` cho công cụ đó; nếu quá ba công cụ cần alias thì lùi hẳn về TypeScript 6 và ghi ADR |
| Biome diễn đạt được hai luật giới hạn import | Không có luật tương ứng | Viết một test Vitest quét import và đỏ khi vi phạm |
| Paraglide chạy trên Workers khi tắt `nodejs_compat` | Lỗi `AsyncLocalStorage` | Bật cờ, ghi lý do |
| Orval đọc được OpenAPI 3.1 do .NET sinh | Sinh thiếu kiểu hoặc lỗi | Phương án lùi: openapi-typescript kèm openapi-fetch với alias TypeScript 6 |
