---
source: docs/adr/0025-update-dependencies-with-renovate.md
source_sha256: feb5c541e7b88e2978aace023f4226081668a845f4b9de50075f1540f2b7dbc8
---

# 0025 Cập nhật phụ thuộc bằng Renovate

## Trạng thái

Đã chấp thuận ngày 2026-11-23 (trưởng dự án duyệt theo quyền uỷ nhiệm của chủ dự án).

## Bối cảnh

Trong Giai đoạn 0, việc cập nhật phụ thuộc được thực hiện thủ công theo DEP-05. Trên bốn kho mã nguồn riêng tư gồm .NET 10 LTS, pnpm/Node, OpenTofu và GitHub Actions, cách theo dõi thủ công không thể mở rộng và dễ gây lệch so với các luật ghim phiên bản chính xác, giấy phép và nhánh GitFlow. Bất kỳ bot cập nhật nào cũng phải tạo nhánh `chore/*` dạng kebab-case chữ thường hướng vào `develop` (CORE-02), dùng Conventional Commits không chứa mã luật (CORE-03, CORE-08), ghim phiên bản chính xác và SHA commit đầy đủ cho GitHub Actions (CORE-09, CORE-14), tránh các gói bị cấm (CORE-01, DEP-01), giữ dưới .NET 11 (ADR 0005), tôn trọng tuổi phát hành tối thiểu của pnpm ở frontend (ADR 0015), và không bao giờ tự merge khi chưa có sự đồng ý của chủ dự án (GIT-05, CORE-16).

## Quyết định

Dùng ứng dụng Renovate GitHub App được lưu trữ sẵn cho cả bốn kho mã nguồn riêng tư (`ariadnev-feed`, `ariadnev-feed-backend`, `ariadnev-feed-infra`, `ariadnev-feed-frontend`). Renovate mang giấy phép AGPL-3.0-only và chạy như một dịch vụ độc lập không chỉnh sửa, phù hợp với tầng độc lập của CORE-01 và ADR 0004.

Ghi chính sách dùng chung một lần tại `renovate/default.json` trong repo workspace và kế thừa từ `renovate.json` của từng repo qua `local>bavanchun/ariadnev-feed//renovate/default.json`, thu hẹp `enabledManagers` theo từng repo (`github-actions` ở workspace; `nuget` và `github-actions` ở backend; `terraform` và `github-actions` ở infra; `npm` và `github-actions` ở frontend):

- **Nhánh và commit**: đặt `baseBranchPatterns` là `["develop"]`, `branchPrefix` là `"chore/"`, `additionalBranchPrefix` là `"renovate-"`, và `branchNameStrict` là `true` để nhánh sinh ra khớp `chore/renovate-*` dạng kebab-case. Dùng `:semanticCommits` với `chore(deps)` cho phụ thuộc và `ci(actions)` cho GitHub Actions.
- **Ghim phiên bản và tuổi phát hành**: đặt `rangeStrategy` là `"pin"`, kế thừa `helpers:pinGitHubActionDigests`, và đặt `minimumReleaseAge` là `"3 days"` cùng `internalChecksFilter` `"strict"` (lớn hơn ngưỡng `minimumReleaseAge` mặc định 1 ngày tương đương 1440 phút của pnpm ở frontend).
- **Danh sách cấm và trần .NET 10**: tắt mọi mục NuGet và npm từ `.policy/packages-denied.txt` trong `packageRules`, đồng thời chặn trần các gói NuGet đi theo runtime .NET (`Microsoft.AspNetCore.*`, `Microsoft.EntityFrameworkCore*`, `Microsoft.Extensions.*`, `System.*`, `dotnet-ef`, `Npgsql`, `Npgsql.*`) và nguồn dữ liệu SDK `dotnet-version` bằng `allowedVersions` `"<11.0.0"`. Việc lên phiên bản .NET major mới cần một ADR riêng.
- **Gom nhóm và lịch chạy**: gom các gói Microsoft .NET 10, OpenTelemetry, Aspire, gRPC, Testcontainers, xUnit và Npgsql thành mỗi nhóm một pull request; chạy hằng tuần (`"before 6am on monday"`, múi giờ `Asia/Ho_Chi_Minh`) với `prConcurrentLimit: 5`, `prHourlyLimit: 2`, và tắt `lockFileMaintenance` trong giai đoạn này.
- **Lock file OpenTofu và NuGet**: trỏ tra cứu `terraform-provider` và `terraform-module` về `https://registry.opentofu.org` để Renovate cập nhật `.terraform.lock.hcl` ngay trong tiến trình, và tắt `required_version` ở manager `terraform` để không bao giờ đề xuất bản phát hành HashiCorp Terraform đè lên `.opentofu-version`. Tắt cập nhật của Renovate đối với tham chiếu workflow dùng chung `bavanchun/ariadnev-feed` để đồng bộ gói policy vẫn đi theo GIT-06. Với NuGet, Renovate làm mới `packages.lock.json` qua `dotnet restore --force-evaluate`; nếu ứng dụng được lưu trữ không thể sinh lại lock file cho một pull request, bước restore `--locked-mode` của CI sẽ báo đỏ và git agent sẽ sinh lại lock file trên nhánh Renovate trước khi merge.
- **Duyệt của chủ dự án và ranh giới thủ công**: giữ `automerge` là `false`. Mọi pull request từ Renovate đều cần sự đồng ý của chủ dự án trước khi merge (GIT-05). Các pull request chạm vào `.github/workflows/**` được gắn nhãn `needs-owner` và ghi chú trong nội dung PR `"Workflow change: owner agreement required"` (CORE-16). Các manager tuỳ chỉnh/regex và cập nhật ảnh container (nguồn dữ liệu `docker`) giữ ở trạng thái tắt; ảnh container và công cụ CI ghim bằng checksum tiếp tục cập nhật thủ công theo DEP-04.

## Hệ quả

- `renovate.json` của từng repo phải được merge vào `develop` trước khi chủ dự án cài ứng dụng Renovate GitHub App lên repo đó; nếu không, Renovate sẽ mở PR onboarding từ nhánh `renovate/configure`, vốn bị CORE-02 từ chối.
- Vì các repo đều là riêng tư, Renovate GitHub App phải được cài trên cả repo workspace lẫn từng repo con để phân giải preset `local>` thành công.
- Khi thêm hoặc bớt mục trong `.policy/packages-denied.txt`, cần đồng bộ lại quy tắc cấm tương ứng trong `renovate/default.json`, còn job CI `licences` vẫn là cổng kiểm cuối cùng.
- Công cụ `renovate-config-validator --strict` được ghim ở `renovate@44.257.9` cho bước kiểm tra cục bộ theo CORE-09.

## Phương án đã loại

- **GitHub Dependabot**: Dù tuỳ chọn chính thức của GitHub Dependabot hỗ trợ tuỳ biến `pull-request-branch-name` (tiền tố, dấu phân cách, chữ thường và mẫu), gom nhóm phụ thuộc, `cooldown`, OpenTofu và cập nhật SHA của GitHub Actions, GitHub không hỗ trợ gốc cơ chế kế thừa preset cấu hình dùng chung xuyên repo (`extends`). Mỗi repo sẽ phải nhân bản và tự giữ đồng bộ file `.github/dependabot.yml` riêng cho danh sách gói bị cấm, quy tắc gom nhóm và trần phiên bản .NET 10.
- **Tiếp tục cập nhật thủ công**: Giữ quy trình thủ công của Giai đoạn 0 theo DEP-05 tạo thêm công sức lặp lại trên bốn repo và tăng nguy cơ trễ bản vá lỗi và bảo mật.

## Nguồn

- [ADR 0004 Áp dụng hai tầng giấy phép](0004-apply-two-licence-tiers.md)
- [ADR 0005 Chọn mục tiêu .NET 10 LTS](0005-target-dotnet-10-lts.md)
- [ADR 0015 Dùng bộ công cụ frontend](0015-use-frontend-toolchain.md)
- [ADR 0016 Dùng OpenTofu với state mã hoá trên R2](0016-use-opentofu-with-r2-state.md)
- [Luật phụ thuộc và giấy phép](../rules/dependencies-and-licences.md)
- [Luật quy trình Git](../rules/git-workflow.md)
- [Lộ trình triển khai](../roadmap/roadmap.md)
- [Tuỳ chọn cấu hình Renovate](https://docs.renovatebot.com/configuration-options/)
- [Preset cấu hình dùng chung của Renovate](https://docs.renovatebot.com/config-presets/)
- [Tài liệu tuỳ chọn GitHub Dependabot](https://docs.github.com/en/code-security/dependabot/working-with-dependabot/dependabot-options-reference)
