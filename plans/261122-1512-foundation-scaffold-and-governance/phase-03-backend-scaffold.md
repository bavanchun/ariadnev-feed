---
phase: 3
title: "Phase 3: Backend scaffold"
status: todo
priority: P1
effort: 2d
dependencies: [1]
---

# Phase 3: Backend scaffold

## Overview

Dựng solution .NET 10 theo Clean Architecture với hai host, bốn lớp kiểm thử, AppHost của Aspire và CI, sao cho mọi luật backend đều có một bước kiểm tra chạy thật. Không có tính năng sản phẩm nào trong phase này.

## Context

- Repo: `backend/` (GitHub `bavanchun/ariadnev-feed-backend`). Sở hữu toàn bộ thư mục này, không sửa gì bên ngoài.
- Chạy song song với phase 4, 5, 6. Hợp đồng API mầm lấy từ `.policy/contracts/openapi-seed-v1.json` do phase 1 phát.
- Điều kiện trước: phase 1 đã merge; chủ dự án đã cho phép cài Aspire CLI.
- Luật áp dụng: `00-core.md`, `backend-architecture.md`, `api-contract.md`, `data-and-messaging.md`, `testing.md`, `observability.md`, `dependencies-and-licences.md`.

## Skills

`ak-docs-seeker` (bắt buộc trước khi ghim mỗi gói), `ak-backend-development` (tham chiếu thiết kế API và bảo mật; skill này không có nội dung riêng cho .NET), `ak-databases` (PostgreSQL, migration), `ak-test` (chạy và đọc kết quả test), `ak-devops` (Docker, GitHub Actions), `ak-security` (quét secret và phụ thuộc), `ak-folder-context` (`AGENTS.md` của repo), `ak-debug` rồi `ak-fix` khi có lỗi, `ak-git`.

## Pinned versions

Kiểm chứng ngày 2026-11-22. Worker phải tra lại bằng `ak-docs-seeker` và ghi mọi sai khác vào PR.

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
| Ảnh container | `postgres` 18.x kèm pgvector, `valkey/valkey` 9.2, `rabbitmq` bản management, `grafana/otel-lgtm` 0.41.1 |

Gói bị cấm theo CORE-01: MediatR, MassTransit, AutoMapper, FluentAssertions, SonarAnalyzer.CSharp.

## Architecture

```
backend/
  AriadnevFeed.slnx
  global.json  Directory.Build.props  Directory.Packages.props  .editorconfig  nuget.config
  src/
    AriadnevFeed.Domain/            không phụ thuộc project nào
    AriadnevFeed.Application/       -> Domain
    AriadnevFeed.Infrastructure/    -> Application
    AriadnevFeed.Contracts/         file .proto dùng chung, sinh code cho cả client và server
    AriadnevFeed.ServiceDefaults/   OpenTelemetry, health check, service discovery
    AriadnevFeed.Api/               host REST: -> Application, Infrastructure, Contracts, ServiceDefaults
    AriadnevFeed.Ingestion/         host worker và gRPC: cùng các phụ thuộc như Api
    AriadnevFeed.AppHost/           Aspire, Sdk="Microsoft.NET.Sdk"
  tests/
    AriadnevFeed.Domain.Tests/  AriadnevFeed.Application.Tests/
    AriadnevFeed.Api.IntegrationTests/  AriadnevFeed.Ingestion.IntegrationTests/
    AriadnevFeed.ArchitectureTests/  AriadnevFeed.Api.ContractTests/
  api/openapi/v1.json               tài liệu OpenAPI 3.1 sinh lúc build, có commit
  .policy/                          chép từ workspace, không sửa tay
  .github/  lefthook.yml  GitVersion.yml  cliff.toml  renovate.json
  AGENTS.md  CLAUDE.md  README.md  docs/vi/_root/
```

Trong `Domain`, `Application`, `Infrastructure`, code chia theo thư mục module; phase này chỉ tạo một module `Platform` chứa phần dùng chung. Hai host không tham chiếu lẫn nhau: chúng nói chuyện qua gRPC (`Contracts`) và RabbitMQ.

## What the scaffold contains

| Hạng mục | Nội dung tối thiểu để luật có thứ để kiểm |
|---|---|
| `Directory.Build.props` | `Nullable=enable`, `TreatWarningsAsErrors=true`, `AnalysisLevel=latest-recommended`, `EnforceCodeStyleInBuild=true`, hai bộ analyzer |
| `Directory.Packages.props` | Central Package Management, ghim transitive, lock file bật |
| `Api` | Nhóm route `/v1`; `GET /v1` trả tài nguyên gốc HAL-FORMS có link `self`; Problem Details theo RFC 9457; sinh OpenAPI 3.1 lúc build vào `api/openapi/v1.json`; Scalar chỉ bật ở môi trường Development |
| Lớp HAL-FORMS | Kiểu `Link`, `Template`, phong bì tài nguyên, converter `System.Text.Json`, thương lượng hai media type; đặt trong `Api` |
| `Ingestion` | Dịch vụ gRPC health chuẩn và một RPC `GetStatus` khai trong `Contracts/ingestion/v1/status.proto` |
| `Infrastructure` | `DbContext` chưa có thực thể nghiệp vụ, quy ước khoá UUID v7, đăng ký Npgsql, Valkey, RabbitMQ lấy cấu hình từ Aspire |
| `AppHost` | Postgres kèm database, Valkey, RabbitMQ, container `grafana/otel-lgtm`, hai host với `WithReference` và `WaitFor` |
| Test kiến trúc | Hướng phụ thuộc giữa các tầng; Domain không tham chiếu gói hạ tầng; kiểu sinh từ proto không xuất hiện trong Domain và Application; hai host không tham chiếu nhau; không project nào tham chiếu gói bị cấm |
| Test hợp đồng | Tài liệu sinh ra trùng file đã commit; `GET /v1` đúng media type và có `_links.self`; tài liệu sinh ra tương thích với hợp đồng mầm (kiểm bằng oasdiff) |
| Test tích hợp | Mỗi host khởi động với Postgres, Valkey, RabbitMQ thật trong Testcontainers và health check trả về khoẻ |
| Test đơn vị | Lớp HAL-FORMS: tuần tự hoá phong bì, link, template |

Dispatcher, outbox, consumer và mọi thực thể nghiệp vụ thuộc Giai đoạn 1A, không làm ở đây.

## CI

`.github/workflows/ci.yml` chạy trên PR vào `develop` và `main`, mọi action ghim SHA:

| Job | Việc |
|---|---|
| `policy` | Gọi workflow tái sử dụng của workspace theo SHA mà phase 1 ghi lại |
| `build` | `dotnet restore --locked-mode`, `dotnet build` (cảnh báo là lỗi), `dotnet format --verify-no-changes`, test đơn vị và kiến trúc |
| `integration` | Test tích hợp bằng Testcontainers |
| `contract` | Sinh lại OpenAPI và `git diff --exit-code`; oasdiff so với nhánh đích; Spectral lint |
| `licences` | Đối chiếu giấy phép gói NuGet (kể cả transitive) với `.policy/licences-allowed.txt` |
| `required` | Job tổng hợp, luôn chạy, đỏ nếu bất kỳ job nào ở trên đỏ; đây là status check duy nhất mà ruleset yêu cầu |

Không dùng bộ lọc `paths` ở cấp workflow, vì check bị bỏ qua sẽ treo ở trạng thái Pending.

## Implementation Steps

1. Chạy `bash ../policy/sync.sh backend` để nhận `.policy/`; tạo nhánh `feature/solution-scaffold` từ `develop`.
2. Cài Aspire CLI sau khi chủ dự án cho phép; ghi phiên bản vào `README.md`.
3. Tạo `global.json`, `Directory.Build.props`, `Directory.Packages.props`, `.editorconfig`, `nuget.config`, rồi solution `.slnx` và mười bốn project theo cây thư mục.
4. Viết `ServiceDefaults`, rồi `AppHost`; chạy AppHost và xác nhận mọi tài nguyên khoẻ trên dashboard.
5. Viết lớp HAL-FORMS và endpoint `GET /v1`; bật sinh OpenAPI lúc build; commit `api/openapi/v1.json`.
6. Viết `status.proto`, dịch vụ gRPC trong `Ingestion`, health check cho cả hai host.
7. Viết bốn nhóm test theo bảng trên.
8. Chọn công cụ kiểm giấy phép NuGet: tra bằng `ak-docs-seeker`, chỉ nhận công cụ đạt CORE-01; nếu không có thì viết script đọc metadata giấy phép từ `obj/project.assets.json`. [UNVERIFIED: chưa chọn công cụ]
9. Viết `lefthook.yml` (mở rộng `.policy/lefthook-base.yml`, thêm `dotnet format` trên file staged), `GitVersion.yml` chế độ GitFlow, `cliff.toml`, `renovate.json`.
10. Viết `ci.yml`, mẫu PR, `AGENTS.md`, `CLAUDE.md`, `README.md` và bản dịch.
11. Mở PR vào `develop`; chờ CI xanh; merge bằng squash.

## Todo

- [ ] Nhận `.policy/` và tạo nhánh làm việc
- [ ] Cài Aspire CLI sau khi được phép
- [ ] Tạo file cấu hình gốc và solution với mười bốn project
- [ ] Viết `ServiceDefaults` và `AppHost`, mọi tài nguyên khoẻ
- [ ] Viết lớp HAL-FORMS và `GET /v1`
- [ ] Sinh và commit `api/openapi/v1.json`
- [ ] Viết `status.proto` và dịch vụ gRPC
- [ ] Viết test đơn vị, kiến trúc, tích hợp, hợp đồng
- [ ] Chọn hoặc viết công cụ kiểm giấy phép
- [ ] Viết hook, GitVersion, git-cliff, Renovate
- [ ] Viết CI với job tổng hợp `required`
- [ ] Viết `AGENTS.md`, `CLAUDE.md`, `README.md` và bản dịch
- [ ] PR vào `develop`, CI xanh, merge

## Success Criteria

- `dotnet build AriadnevFeed.slnx -warnaserror` thoát mã 0.
- `dotnet format --verify-no-changes` thoát mã 0.
- `dotnet test AriadnevFeed.slnx` xanh ở cả sáu project test, với Docker đang chạy.
- Chạy AppHost: Postgres, Valkey, RabbitMQ, otel-lgtm, `api`, `ingestion` đều ở trạng thái khoẻ.
- `curl -H 'Accept: application/prs.hal-forms+json' <địa chỉ api>/v1` trả 200 kèm `_links.self`.
- Sinh lại OpenAPI rồi `git diff --exit-code api/openapi/v1.json` không có khác biệt.
- Thêm thử một tham chiếu từ `Domain` sang `Infrastructure` thì test kiến trúc đỏ; gỡ ra thì xanh lại.
- `grep -rE 'MediatR|MassTransit|AutoMapper|FluentAssertions|SonarAnalyzer' Directory.Packages.props` không có kết quả.
- Job `required` xanh trên PR.

## Risk Assessment

| Giả định | Dấu hiệu sai | Xử lý |
|---|---|---|
| `Aspire.Hosting.Testing` 17 hoạt động với AppHost dạng mới | Không sinh được kiểu `Projects.*` | Test tích hợp dùng Testcontainers trực tiếp, không qua AppHost; ghi vào ADR 0013 |
| `Aspire.Npgsql.EntityFrameworkCore.PostgreSQL` chưa có bản ổn định cho 17 | Chỉ thấy bản preview | Đăng ký `DbContext` thủ công bằng `Aspire.Npgsql` 17.0.0 |
| Ba gói instrumentation (EF Core, gRPC client, Redis) còn prerelease | Không có bản ổn định | Không dùng; dựa vào tracing có sẵn của Npgsql và ASP.NET Core |
| Sinh OpenAPI lúc build chạy được khi không có hạ tầng | Build treo hoặc lỗi kết nối | Bọc phần khởi tạo cần hạ tầng sau một kiểm tra môi trường sinh tài liệu |
| Module Testcontainers Redis chạy được ảnh Valkey | Container không sẵn sàng | Dùng container chung với chiến lược chờ cổng |
| Chủ dự án chọn mỗi dịch vụ một bộ tầng riêng ở bước validate | Quyết định khác bản vẽ trên | Dừng, cập nhật cây thư mục và ADR 0006 trước khi tạo project |
