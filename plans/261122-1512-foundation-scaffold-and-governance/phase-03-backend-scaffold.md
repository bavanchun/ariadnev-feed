---
phase: 3
title: "Phase 3: Backend scaffold"
status: complete
priority: P1
effort: 4d
dependencies: [1]
---

# Phase 3: Backend scaffold

## Overview

Dựng solution .NET 10 theo Clean Architecture với hai host, các lớp nền tự viết (HAL-FORMS, dispatcher, outbox, consumer), sáu project test, kịch bản tải k6, AppHost của Aspire và CI, sao cho mọi luật backend đều có một bước kiểm tra chạy thật. Chưa có nghiệp vụ sản phẩm nào.

## Context

- Repo: `backend/` (GitHub `bavanchun/ariadnev-feed-backend`). Sở hữu toàn bộ thư mục này, không sửa gì bên ngoài.
- Chạy song song với phase 4, 5, 6.
- Điều kiện trước: phase 1 đã merge và điều phối viên đã cho SHA ghim của workspace (gọi là `POLICY_SHA`). Chủ dự án đã đồng ý cho cài Aspire CLI ngày 2026-11-22.
- Quyết định đã chốt ở bước validate: hai host dùng chung ba tầng, chia theo module; một database, mỗi module một schema; khung gồm cả dispatcher và outbox.
- Luật áp dụng: `core.md`, `backend-architecture.md`, `api-contract.md`, `data-and-messaging.md`, `testing.md`, `observability.md`, `dependencies-and-licences.md`.

## Skills

`ak-docs-seeker` (bắt buộc trước khi ghim mỗi gói), `ak-backend-development` (tham chiếu thiết kế API và bảo mật; skill này không có nội dung riêng cho .NET), `ak-databases` (PostgreSQL, migration, outbox), `ak-test`, `ak-devops` (Docker, GitHub Actions), `ak-security`, `ak-folder-context`, `ak-debug` rồi `ak-fix` khi có lỗi, `ak-git`.

## Pinned versions

Kiểm chứng ngày 2026-11-22. Worker tra lại bằng `ak-docs-seeker` và ghi mọi sai khác vào PR.

| Thành phần | Phiên bản |
|---|---|
| Target framework, SDK | `net10.0`; `global.json` ghim dải 10.0.400 với `rollForward: latestFeature` |
| Gói Microsoft (ASP.NET Core, EF Core, OpenApi, ApiDescription.Server) | 10.0.15 |
| Npgsql, Npgsql.EntityFrameworkCore.PostgreSQL, Npgsql.OpenTelemetry | 10.0.4 |
| Dapper | 2.1.100 |
| Aspire (AppHost, Hosting.Dotnet, PostgreSQL, Valkey, RabbitMQ, Testing) | 17.0.0 |
| OpenTelemetry (SDK, Hosting, OTLP, AspNetCore, Http, Runtime) | 1.21.0 |
| Grpc.AspNetCore, Grpc.Net.Client, Grpc.Net.ClientFactory, Grpc.Tools, HealthChecks | 2.85.0 |
| Google.Protobuf | 3.36.2 |
| RabbitMQ.Client | 7.2.2 |
| StackExchange.Redis | 3.4.35 |
| Scalar.AspNetCore | 3.1.1 |
| xunit.v3 | 4.0.3 |
| Testcontainers (PostgreSql, Redis, RabbitMq, XunitV3) | 4.17.0 |
| TngTech.ArchUnitNET và bản xUnitV3 | 0.13.5 |
| Verify.XunitV3 | 33.7.2 |
| AwesomeAssertions | 9.6.0 |
| NSubstitute | 6.2.0 |
| Meziantou.Analyzer | 3.0.342 |
| Roslynator.Analyzers | 5.0.1 |
| oasdiff | 1.39.0 |
| k6 | dòng 2.x hiện hành, ghim bản chính xác khi làm |
| Ảnh container | `postgres` 18.x kèm pgvector, `valkey/valkey` 9.2, `rabbitmq` bản management, `grafana/otel-lgtm` 0.41.1 |

## Architecture

```
backend/
  AriadnevFeed.slnx
  global.json  Directory.Build.props  Directory.Packages.props  .editorconfig  nuget.config
  src/
    AriadnevFeed.Domain/            không phụ thuộc project nào
    AriadnevFeed.Application/       -> Domain; trừu tượng và dispatcher cho command, query
    AriadnevFeed.Infrastructure/    -> Application; EF Core, outbox, inbox, RabbitMQ, Valkey
    AriadnevFeed.Contracts/         file .proto dùng chung, sinh code cho cả client và server
    AriadnevFeed.ServiceDefaults/   OpenTelemetry, health check, service discovery
    AriadnevFeed.Api/               host REST: -> Application, Infrastructure, Contracts, ServiceDefaults
    AriadnevFeed.Ingestion/         host worker và gRPC: cùng các phụ thuộc như Api
    AriadnevFeed.AppHost/           Aspire, Sdk="Microsoft.NET.Sdk", đăng ký bằng AddDotnetProject
  tests/
    AriadnevFeed.Domain.Tests/  AriadnevFeed.Application.Tests/
    AriadnevFeed.Api.IntegrationTests/  AriadnevFeed.Ingestion.IntegrationTests/
    AriadnevFeed.ArchitectureTests/  AriadnevFeed.Api.ContractTests/
  api/openapi/v1.json               tài liệu OpenAPI 3.1 sinh lúc build, có commit
  load/smoke.js                     kịch bản k6
  tools/                            script kiểm gói và giấy phép, checksum của script cài Aspire CLI
  .policy/                          tạo bằng sync.sh, không sửa tay
  .github/  .claude/settings.json  lefthook.yml  cliff.toml
  AGENTS.md  CLAUDE.md  README.md  docs/vi/_root/
```

Trong `Domain`, `Application`, `Infrastructure`, code chia theo thư mục module. Phase này chỉ tạo module `Platform`, sở hữu schema Postgres `platform`. Hai host không tham chiếu lẫn nhau: chúng nói chuyện qua gRPC và RabbitMQ.

## What the scaffold contains

| Hạng mục | Nội dung |
|---|---|
| `Directory.Build.props` | `Nullable=enable`, `TreatWarningsAsErrors=true`, `AnalysisLevel=latest-recommended`, `EnforceCodeStyleInBuild=true`, hai bộ analyzer |
| `Directory.Packages.props` | Central Package Management, ghim transitive, lock file bật |
| `Api` | Nhóm route `/v1`; `GET /v1` trả tài nguyên gốc HAL-FORMS có link `self`; Problem Details theo RFC 9457; sinh OpenAPI 3.1 lúc build vào `api/openapi/v1.json`; Scalar chỉ bật ở môi trường Development |
| Lớp HAL-FORMS | Kiểu `Link`, `Template`, phong bì tài nguyên, converter `System.Text.Json`, thương lượng hai media type; đặt trong `Api` |
| Dispatcher | Trong `Application`: `ICommand`, `IQuery<TResult>`, handler tương ứng, dispatcher phân giải handler từ DI; hành vi cắt ngang (ghi log, kiểm dữ liệu vào, transaction) viết dạng decorator |
| Outbox | Trong `Infrastructure`: bảng `platform.outbox_messages`; sự kiện tích hợp được ghi vào outbox trong cùng transaction với thay đổi trạng thái; `BackgroundService` đọc outbox và phát lên RabbitMQ có xác nhận của publisher |
| Consumer | Lớp nền nhận tin từ RabbitMQ; bảng `platform.inbox_messages` bảo đảm mỗi tin chỉ được xử lý một lần; tin lỗi vào hàng đợi dead-letter |
| `Ingestion` | Dịch vụ gRPC health chuẩn và RPC `GetStatus` khai trong `Contracts/ingestion/v1/status.proto`, xử lý qua dispatcher bằng một query |
| `Infrastructure` | `DbContext` với cấu hình outbox và inbox, quy ước khoá UUID v7, migration đầu tiên, đăng ký Npgsql, Valkey, RabbitMQ lấy cấu hình từ Aspire |
| `AppHost` | Postgres kèm database, Valkey, RabbitMQ, container `grafana/otel-lgtm`, hai host với `WithReference` và `WaitFor` |

Các kiểu sự kiện nghiệp vụ, thực thể nghiệp vụ, nguồn tin và đăng nhập thuộc Giai đoạn 1A.

## Tests

| Project | Kiểm gì |
|---|---|
| `Domain.Tests`, `Application.Tests` | Dispatcher gọi đúng handler và đúng thứ tự decorator; lỗi khi thiếu handler |
| `Api.IntegrationTests` | Host khởi động với Postgres, Valkey, RabbitMQ thật trong Testcontainers; health check khoẻ; `GET /v1` đúng media type |
| `Ingestion.IntegrationTests` | Một command ghi trạng thái và một dòng outbox trong cùng transaction; rollback thì không còn dòng outbox; publisher đưa tin lên RabbitMQ; consumer xử lý đúng một lần khi tin bị gửi lại; `GetStatus` qua gRPC trả kết quả |
| `ArchitectureTests` | Hướng phụ thuộc giữa các tầng; Domain không tham chiếu gói hạ tầng; kiểu sinh từ proto không xuất hiện trong Domain và Application; hai host không tham chiếu nhau; module không tham chiếu nội bộ của module khác |
| `Api.ContractTests` | Tài liệu sinh ra trùng file đã commit; `GET /v1` có `_links.self`; `oasdiff breaking` từ hợp đồng mầm sang tài liệu sinh ra không báo thay đổi phá vỡ nào cho thao tác `GET /v1` |

Sự kiện dùng trong test tích hợp được khai báo trong project test, không nằm trong code sản phẩm.

## Dependency and licence checks

Test kiến trúc không thấy được một gói chưa dùng tới, và bản cũ của các thư viện bị cấm vẫn mang giấy phép dễ dãi. Vì vậy kiểm theo tên gói:

- `tools/check-packages.sh`: chạy `dotnet list package --include-transitive --format json`, đỏ nếu có tên gói nằm trong `.policy/packages-denied.txt`; đỏ nếu bất kỳ file `.csproj` nào dùng `VersionOverride`.
- `tools/check-licences.sh`: đọc biểu thức giấy phép từ file `.nuspec` của từng gói đã restore, đối chiếu `.policy/licences-allowed.txt`; biểu thức có `OR` chỉ đạt khi có một vế thuộc danh sách tầng thư viện. [UNVERIFIED: chưa chọn công cụ có sẵn; tra bằng `ak-docs-seeker`, chỉ nhận công cụ đạt CORE-01, nếu không có thì tự viết script này]

## CI

`.github/workflows/ci.yml` theo hợp đồng CI của phase 1: chạy trên `pull_request` và `push` cho `develop` và `main`, `permissions: {}` ở cấp workflow, mọi action ghim SHA.

| Job | Việc |
|---|---|
| `policy` | Gọi workflow dùng chung của workspace tại `POLICY_SHA` |
| `build` | `dotnet restore --locked-mode`, `dotnet build` (cảnh báo là lỗi), `dotnet format --verify-no-changes`, test đơn vị và kiến trúc |
| `integration` | Hai project test tích hợp bằng Testcontainers |
| `contract` | Sinh lại OpenAPI và `git diff --exit-code`; `oasdiff breaking` so với file ở nhánh đích, và so với hợp đồng mầm khi nhánh đích chưa có file; Spectral lint |
| `licences` | `tools/check-packages.sh` và `tools/check-licences.sh` |
| `required` | Luôn chạy; đỏ trừ khi mọi job trên có kết quả `success` |

## Implementation Steps

1. Tạo worktree của workspace tại `POLICY_SHA` trong một thư mục tạm và chạy `bash <thư mục tạm>/policy/sync.sh /Users/vchun/Codes/My-projects/AriadnevFeed/backend`. Tạo nhánh `feature/solution-scaffold` từ `develop`.
2. Cài Aspire CLI: tải script cài đặt về file, đọc, ghi SHA-256 vào `tools/aspire-install.sha256`, rồi mới chạy. Ghi phiên bản vào `README.md`.
3. Thử nghiệm trước khi viết CI: build project AppHost trong một container sạch không có Aspire CLI. Nếu build lỗi hoặc có cảnh báo thì job `build` cài Aspire CLI theo đúng phiên bản và checksum đã ghi. Ghi kết quả vào PR để phase 2 cập nhật ADR 0013.
4. Tạo `global.json`, `Directory.Build.props`, `Directory.Packages.props`, `.editorconfig`, `nuget.config`, solution `.slnx` và mười bốn project.
5. Viết `ServiceDefaults`, rồi `AppHost`; chạy AppHost và xác nhận mọi tài nguyên khoẻ.
6. Viết lớp HAL-FORMS và `GET /v1`; bật sinh OpenAPI lúc build; commit `api/openapi/v1.json`.
7. Viết dispatcher và decorator trong `Application`.
8. Viết outbox, publisher, lớp nền consumer, inbox; tạo migration đầu tiên cho schema `platform`.
9. Viết `status.proto`, dịch vụ gRPC và query `GetStatus` trong `Ingestion`; health check cho cả hai host.
10. Viết sáu project test theo bảng.
11. Viết `load/smoke.js`: gọi `GET /v1` với ngưỡng tỉ lệ lỗi bằng 0 và ngưỡng p95; chạy thử với AppHost đang chạy.
12. Viết hai script trong `tools/`.
13. Viết `lefthook.yml` (mở rộng `.policy/lefthook-base.yml`, thêm `dotnet format` trên file staged), `cliff.toml`, `.claude/settings.json` nối `.policy/hooks/agent-guard.sh`.
14. Viết `ci.yml`, mẫu PR, `AGENTS.md`, `CLAUDE.md`, `README.md` và bản dịch; chạy `bash .policy/check-docs-parity.sh .` và `bash .policy/hooks/check-ci-contract.sh .github/workflows/ci.yml dotnet`.
15. Mở PR vào `develop`; chờ CI xanh; merge bằng squash.

## Todo

- [x] Nhận `.policy/` từ `POLICY_SHA` và tạo nhánh làm việc
- [x] Cài Aspire CLI có ghi checksum script
- [x] Thử build AppHost trên môi trường sạch và ghi kết quả
- [x] Tạo file cấu hình gốc và solution với mười bốn project
- [x] Viết `ServiceDefaults` và `AppHost`, mọi tài nguyên khoẻ
- [x] Viết lớp HAL-FORMS và `GET /v1`
- [x] Sinh và commit `api/openapi/v1.json`
- [x] Viết dispatcher và decorator
- [x] Viết outbox, publisher, consumer, inbox và migration
- [x] Viết `status.proto`, dịch vụ gRPC, query `GetStatus`
- [x] Viết sáu project test
- [x] Viết kịch bản k6 và chạy thử
- [x] Viết script kiểm gói và giấy phép
- [x] Viết hook, git-cliff, `.claude/settings.json`
- [x] Viết CI đạt hợp đồng CI
- [x] Viết `AGENTS.md`, `CLAUDE.md`, `README.md` và bản dịch
- [x] PR vào `develop`, CI xanh, merge

## Success Criteria

- `dotnet build AriadnevFeed.slnx -warnaserror` và `dotnet format --verify-no-changes` thoát mã 0.
- `dotnet test AriadnevFeed.slnx` xanh ở cả sáu project test, với Docker đang chạy.
- Chạy AppHost: Postgres, Valkey, RabbitMQ, otel-lgtm, `api`, `ingestion` đều khoẻ.
- `curl -H 'Accept: application/prs.hal-forms+json' <địa chỉ api>/v1` trả 200 kèm `_links.self`.
- Sinh lại OpenAPI rồi `git diff --exit-code api/openapi/v1.json` không có khác biệt.
- Test outbox: commit thì tin tới consumer đúng một lần; rollback thì không tin nào được phát.
- Thêm thử một tham chiếu từ `Domain` sang `Infrastructure` thì test kiến trúc đỏ; gỡ ra thì xanh lại.
- Thêm thử `PackageVersion` và `PackageReference` cho MediatR 12.5.0 thì `tools/check-packages.sh` đỏ; gỡ ra thì xanh lại.
- `k6 run load/smoke.js` đạt mọi ngưỡng khi AppHost đang chạy.
- `bash .policy/hooks/check-ci-contract.sh .github/workflows/ci.yml dotnet` thoát mã 0 và job `required` xanh trên PR.

## Risk Assessment

| Giả định | Dấu hiệu sai | Xử lý |
|---|---|---|
| AppHost build được trên CI | Lỗi hoặc cảnh báo ASPIRE013 khi không có CLI | Job `build` cài Aspire CLI có ghim và checksum (bước 3) |
| `Aspire.Hosting.Testing` 17 hoạt động với AppHost dạng mới | Không sinh được kiểu `Projects.*` | Test tích hợp dùng Testcontainers trực tiếp, không qua AppHost |
| `Aspire.Npgsql.EntityFrameworkCore.PostgreSQL` chưa có bản ổn định cho 17 | Chỉ thấy bản preview | Đăng ký `DbContext` thủ công bằng `Aspire.Npgsql` 17.0.0 |
| Ba gói instrumentation (EF Core, gRPC client, Redis) còn prerelease | Không có bản ổn định | Không dùng; dựa vào tracing có sẵn của Npgsql và ASP.NET Core |
| Sinh OpenAPI lúc build chạy được khi không có hạ tầng | Build treo hoặc lỗi kết nối | Bọc phần khởi tạo cần hạ tầng sau một kiểm tra môi trường sinh tài liệu |
| Tài liệu .NET sinh ra tương thích với hợp đồng mầm | `oasdiff breaking` báo thay đổi phá vỡ ở `GET /v1` | Sửa endpoint cho khớp; nếu hợp đồng mầm sai thì báo điều phối viên để phase 1 sửa, không tự sửa `.policy/` |
| Module Testcontainers Redis chạy được ảnh Valkey | Container không sẵn sàng | Dùng container chung với chiến lược chờ cổng |

## Security Considerations

- Chuỗi kết nối và mật khẩu hạ tầng local do Aspire sinh, không commit.
- Outbox và log không chứa secret hay dữ liệu cá nhân.
- Script cài đặt tải từ mạng chỉ chạy sau khi đã đọc và ghi checksum (CORE-09).
