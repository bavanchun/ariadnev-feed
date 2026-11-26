---
source: docs/rules/enforcement-matrix.md
source_sha256: 45cddc82031097e0519352c719d82b6aa4839e4a7976217553d2860d932be3bd
---
# Ma trận cưỡng chế

Mỗi mã luật trong `00-core.md` và các file chuyên đề có đúng một dòng. Công cụ tuân thủ đọc file này để gọi tên luật bị vi phạm, nên hãy giữ nguyên định dạng dòng.

Mức độ:

- **chặn trước (prevent)**: một cơ chế chặn chính hành động đó (hook local, hook của agent) hoặc chặn nó vào nhánh được bảo vệ (ruleset cộng check bắt buộc).
- **phát hiện sau (detect)**: vi phạm chỉ được tìm ra khi nó đã tồn tại, hoặc tác giả thay đổi có thể vượt qua cơ chế (job trên sự kiện push, cổng tuân thủ, mọi thứ chính pull request định nghĩa).
- **chỉ review (review)**: chỉ người hoặc agent đọc thay đổi mới biết. Cột cuối nói vì sao không công cụ nào làm được.

Tên cơ chế: `hook` là git hook của lefthook trong `.policy/lefthook-base.yml`; `policy job` là workflow dùng chung `.github/workflows/policy.yml`; `agent guard` là `.policy/hooks/agent-guard.sh` nối trong `.claude/settings.json` (chỉ Claude Code); `gate` là script tuân thủ của workspace; `ruleset` là ruleset GitHub quản lý từ repo `infra`.

| Mã | Cơ chế | Cấu hình | Mức | Vì sao công cụ không làm được hơn |
|---|---|---|---|---|
| CORE-01 | Job CI `licences` với danh sách giấy phép và tên gói | `backend/tools/check-packages.sh`, `backend/tools/check-licences.sh`, `frontend/scripts/check-packages.sh`, `.policy/licences-*.txt`, `.policy/packages-denied.txt` | chặn trước | Ảnh, binary, provider và action không có nguồn giấy phép máy đọc được (DEP-04). |
| CORE-02 | `hook` pre-push; bước nhánh của `policy job` | `.policy/hooks/check-branch-name.sh`, `.policy/lefthook-base.yml` | chặn trước | |
| CORE-03 | `hook` commit-msg; các bước commit và tiêu đề của `policy job` | `.policy/hooks/check-commit-msg.sh` | chặn trước | Chỉ tiêu đề do chính git viết cho một merge (ví dụ `Merge branch 'main' into develop`) mới bỏ qua kiểm định dạng ở hook commit-msg; tiêu đề pull request không được miễn. |
| CORE-04 | `ruleset`; `hook` pre-push; `agent guard` từ chối; kiểm merge trên sự kiện push của `policy job` | `infra/stacks/github`, `.policy/lefthook-base.yml`, `.policy/hooks/agent-guard.sh`, `.github/workflows/policy.yml` | chặn trước | Agent chỉ dùng [script được chấp thuận trong ADR 0021](../adr/0021-allow-scripted-direct-push-refusal-probe.md) để xác minh GitHub từ chối push trực tiếp. |
| CORE-05 | `agent guard` hỏi với `gh pr merge` vào `main` | `.policy/hooks/agent-guard.sh` | chỉ review | Tài khoản dùng chung và số duyệt là 0, nên GitHub không phân biệt được sự đồng ý của chủ dự án với của người khác; hook chỉ chạy trong Claude Code. |
| CORE-06 | gitleaks ở `hook` pre-commit và ở `policy job`; mẫu dotenv trong `.gitignore` | `.policy/gitleaks.toml`, `.gitignore` | chặn trước | |
| CORE-07 | `check-docs-parity.sh` cho bản dịch | `.policy/check-docs-parity.sh` | phát hiện sau | Ngôn ngữ của code và comment cần người đọc; kiểm song ngữ chỉ xét sự có mặt và mã băm. |
| CORE-08 | `hook` commit-msg từ chối mã luật trong thông điệp | `.policy/hooks/check-commit-msg.sh` | chỉ review | Tên file, tên test và comment là văn bản tự do; một mẫu sẽ gắn cờ nhầm cả từ hợp lệ. |
| CORE-09 | Central package management, lock file, `packageManager`, cài đặt đóng băng | `backend/Directory.Packages.props`, `frontend/package.json`, các lệnh cài đặt trong CI | phát hiện sau | Việc một script tải về đã được đọc và ghi checksum hay chưa là một hành động, không phải một file. |
| CORE-10 | không có | | chỉ review | Ý định không hiện trong một diff; mã giữ chỗ và giá trị thật trông giống nhau với công cụ. |
| CORE-11 | Bảng sở hữu file trong plan | `plans/*/plan.md` | chỉ review | Phạm vi thuộc về nhiệm vụ, và chỉ lời văn của nhiệm vụ mới định nghĩa được nó. |
| CORE-12 | Check `required` của CI; `check-docs-parity.sh` | `ci.yml` của mỗi repo | phát hiện sau | Việc mọi tài liệu bị ảnh hưởng đã được tìm ra và cập nhật hay chưa cần người đọc. |
| CORE-13 | `agent guard` từ chối việc bỏ qua hook; kiểm hợp đồng với job bị gỡ | `.policy/hooks/agent-guard.sh`, `.policy/hooks/check-ci-contract.sh` | phát hiện sau | Nới một test hay một cài đặt analyzer không có dấu hiệu cố định. |
| CORE-14 | audit `unpinned-uses` của zizmor trong `policy job` | `.github/workflows/policy.yml` | chặn trước | |
| CORE-15 | Mã băm gói trong `policy job`; `agent guard` từ chối việc ghi; `gate` | `.github/workflows/policy.yml`, `.policy/hooks/agent-guard.sh` | chặn trước | |
| CORE-16 | `check-ci-contract.sh` trong `policy job`; `agent guard` hỏi; `gate` | `.policy/hooks/check-ci-contract.sh`, `.policy/ci-required-jobs.txt` | phát hiện sau | Một pull request tự định nghĩa workflow của nó nên có thể bỏ job `policy`; chỉ cổng tuân thủ nhận ra sau đó. |
| GIT-01 | `ruleset`; kiểm tên nhánh | `infra/stacks/github`, `.policy/hooks/check-branch-name.sh` | chặn trước | |
| GIT-02 | kiểm tên nhánh | `.policy/hooks/check-branch-name.sh` | chỉ review | Công cụ kiểm được dạng `release/x.y.z`, không kiểm được số đó có phải số kế tiếp đúng hay không. |
| GIT-03 | cấu hình git-cliff | `cliff.toml` ở mỗi repo | chỉ review | Không ai chứng minh được changelog chưa bị sửa tay nếu không sinh lại và so khác biệt lúc phát hành. |
| GIT-04 | `agent guard` hỏi với merge vào `main`; `ruleset` đòi `required`; review phần mô tả pull request (lời đồng ý được trích của chủ dự án cho repo và phiên bản) | `.policy/hooks/agent-guard.sh`, `infra/stacks/github` | chặn trước | |
| GIT-05 | không có | | chỉ review | Một pull request cập nhật phụ thuộc chưa có dấu hiệu nào công cụ đọc được cho tới khi có bot cập nhật. |
| GIT-06 | kiểm mã băm trong `policy job`; `gate` so từng repo với SHA nó ghim | `.github/workflows/policy.yml`, `scripts/check-conformance.sh` | phát hiện sau | |
| BE-01 | project test kiến trúc | `backend/tests/AriadnevFeed.ArchitectureTests` | chặn trước | |
| BE-02 | project test kiến trúc | `backend/tests/AriadnevFeed.ArchitectureTests` | chỉ review | Test cấm được tham chiếu giữa các project; một thư mục có phải module hợp lý hay không là phán đoán. |
| BE-03 | kiểm tên gói | `backend/tools/check-packages.sh`, `.policy/packages-denied.txt` | phát hiện sau | Một dispatcher tự viết mà sao chép thiết kế của thư viện bị cấm vẫn qua được kiểm tên. |
| BE-04 | project test kiến trúc | `backend/tests/AriadnevFeed.ArchitectureTests` | chặn trước | |
| BE-05 | thuộc tính build; build không cảnh báo | `backend/Directory.Build.props` | chặn trước | |
| BE-06 | build AppHost trong CI | `backend/src/AriadnevFeed.AppHost` | chỉ review | CI build được AppHost nhưng không chạy nổi toàn bộ stack container trên runner được lưu trữ. |
| API-01 | test hợp đồng; so khác biệt OpenAPI | `backend/tests/AriadnevFeed.Api.ContractTests` | chặn trước | |
| API-02 | test hợp đồng và test tích hợp | `backend/tests/AriadnevFeed.Api.ContractTests` | chặn trước | |
| API-03 | test hợp đồng trên tài nguyên gốc | `backend/tests/AriadnevFeed.Api.ContractTests` | chỉ review | Test chỉ phủ tài nguyên gốc; link của mỗi tài nguyên mới cần người đọc. |
| API-04 | test tích hợp | `backend/tests/AriadnevFeed.Api.IntegrationTests` | chỉ review | Test phủ các đường lỗi được chọn, không phủ mọi endpoint. |
| API-05 | test tích hợp cho phân trang cursor | `backend/tests/AriadnevFeed.Api.IntegrationTests/Feed/FeedApiTests.cs`, `backend/tests/AriadnevFeed.Ingestion.IntegrationTests/Feed/FeedReadModelIntegrationTests.cs` | phát hiện sau / chỉ review | Test xác minh các endpoint tập hợp hiện có; chọn cursor thay offset vẫn là kiểm tra thiết kế cho từng endpoint mới. |
| API-06 | test tích hợp cho `ETag` và `If-None-Match` | `backend/tests/AriadnevFeed.Api.IntegrationTests/HypermediaTests.cs`, `backend/tests/AriadnevFeed.Api.IntegrationTests/Feed/FeedApiTests.cs` | phát hiện sau / chỉ review | Test xác minh các endpoint cache được; tài nguyên nào trong tương lai được cache vẫn là quyết định theo từng tài nguyên. |
| API-07 | không có | | chỉ review | Route nào bị giới hạn tần suất là quyết định theo từng route. |
| API-08 | job CI `contract` sinh lại và so khác biệt | `backend/.github/workflows/ci.yml`, `backend/api/openapi/v1.json` | chặn trước | |
| API-09 | các job `contract` ở cả hai repo; `gate` so hai bản | `backend/.github/workflows/ci.yml`, `frontend/.github/workflows/ci.yml`, `frontend/scripts/api-sync.sh` | phát hiện sau | |
| DATA-01 | test kiến trúc quyền sở hữu schema; test tích hợp transaction dùng chung | `backend/tests/AriadnevFeed.ArchitectureTests/SchemaOwnershipTests.cs`, `backend/tests/AriadnevFeed.ArchitectureTests/FeedModuleTests.cs`, `backend/tests/AriadnevFeed.Ingestion.IntegrationTests/SharedTransactionTests.cs` | chặn trước / chỉ review | Test kiến trúc cưỡng chế quyền sở hữu schema trên model EF và ranh giới module; truy vấn SQL thuần và migration thủ công vẫn cần người đọc. |
| DATA-02 | quy ước khoá trong `DbContext` | `backend/src/AriadnevFeed.Infrastructure` | chỉ review | Một entity mới có thể bỏ quy ước bằng code mà công cụ không mô hình hoá. |
| DATA-03 | kiểm migration từng context trong job CI `build` | `backend/tools/check-migrations.sh`, `backend/.github/workflows/ci.yml` | chỉ review | Bảng phân vùng có được viết bằng SQL hay không là phán đoán về migration. |
| DATA-04 | không có | | chỉ review | Sao lưu là một hành động trên database, không phải một file trong repo. |
| DATA-05 | test tích hợp cho đỗ outbox, thử lại/dead-letter inbox, idempotency và truyền trace | `backend/tests/AriadnevFeed.Ingestion.IntegrationTests/{MessagingTests,InboxDeliveryTests,OutboxDeliveryTests,SharedTransactionTests}.cs`, `backend/tests/AriadnevFeed.Ingestion.IntegrationTests/Feed/FeedReadModelIntegrationTests.cs` | chặn trước | |
| DATA-06 | không có | | chỉ review | Chưa chọn bộ lint thay đổi phá vỡ của proto; thêm vào CI khi proto module đầu tiên xuất hiện. |
| FE-01 | scaffold và build | `frontend/.github/workflows/ci.yml` | chỉ review | Build chứng minh app biên dịch được, không chứng minh mọi trang render được phía server. |
| FE-02 | test đơn vị và dấu server-only khi build; e2e không có backend trong CI; luồng chạy local | `frontend/tests/unit/bff-server-only.test.ts`, `frontend/tests/e2e/bff/bff.spec.ts`, `frontend/tests/e2e/journey/` | chặn trước / chỉ review | CI không có backend và chỉ đi qua một số đường; luồng với backend chạy local, và lời gọi thẳng trong code không đi qua cần người đọc. |
| FE-03 | test đơn vị; e2e kiểm vùng lưu trữ và bundle trong CI; luồng đã đăng nhập chạy local | `frontend/tests/unit/bff-server-only.test.ts`, `frontend/tests/e2e/bff/bff.spec.ts`, `frontend/tests/e2e/journey/signed-in.spec.ts` | chặn trước / chỉ review | Các kiểm tra với phiên thật chỉ chạy local và chỉ phủ những đường chúng đi qua. |
| FE-04 | job CI `contract` sinh lại và so khác biệt | `frontend/.github/workflows/ci.yml` | chặn trước | |
| FE-05 | khoá thông điệp có kiểu | bộ thông điệp của `frontend` | chỉ review | Một chuỗi ghi cứng trong JSX không phải lỗi kiểu. |
| FE-06 | test đơn vị về khớp token, màu thô, giá trị tuỳ ý và token chuyển động | `frontend/tests/unit/{tokens,no-raw-colours,no-arbitrary-values,motion-tokens}.test.ts` | chặn trước / chỉ review | Test bắt được các dạng đã biết; một giá trị có lặp lại token bằng cách khác hay không cần người đọc. |
| FE-07 | project Playwright `reduced-motion` | `frontend/playwright.config.ts`, `frontend/tests/e2e/` specs tagged `@motion` | chặn trước / chỉ review | Chỉ phủ các hiệu ứng được ghé qua. |
| FE-08 | ranh giới import trong lint | `frontend/biome.json` | chặn trước | |
| TEST-01 | job CI theo từng lớp; `gate` | `ci.yml` của mỗi repo | phát hiện sau | |
| TEST-02 | check `required` của CI chạy toàn bộ bộ test | `ci.yml` của mỗi repo | chỉ review | "Yếu hơn" là phán đoán về ý nghĩa. |
| TEST-03 | các project test tích hợp | `backend/tests/*IntegrationTests` | chỉ review | Một mock bên trong project test tích hợp vẫn là code hợp lệ. |
| TEST-04 | ngưỡng k6 | `backend/load/smoke.js` | chỉ review | Nó chạy ở cổng phát hành, vốn là một bước do người làm. |
| SEC-01 | gitleaks ở `hook` và `policy job` | `.policy/gitleaks.toml` | chặn trước | |
| SEC-02 | chưa có | | chỉ review | Tính năng chưa tồn tại; pull request của nó thêm test. |
| SEC-03 | test tích hợp cho `AddressGuard`, giới hạn kích thước/timeout và bảo vệ ghi đè ngoài `Development` | `backend/tests/AriadnevFeed.Ingestion.IntegrationTests/Ingestion/{HttpFeedFetcherIntegrationTests,IngestionConfigurationTests,IngestionPipelineIntegrationTests}.cs` | chặn trước / chỉ review | Đã cưỡng chế cho bộ tải feed; các bộ tải ra ngoài tương lai (như endpoint AI tuỳ chỉnh) phải gắn cùng bộ chặn và thêm test. |
| SEC-04 | test tích hợp cho cookie đăng nhập backend (`__Host-ariadnev-signin`); test đơn vị cho các cookie của BFF; luồng trình duyệt chạy local cho cookie phiên | `backend/tests/AriadnevFeed.Api.IntegrationTests/Identity/{GitHubSignInFlowTests,OAuthSecurityTests}.cs`, `frontend/tests/unit/{bff-cookie,auth-sign-in}.test.ts`, `frontend/tests/e2e/journey/signed-in.spec.ts` | phát hiện sau / chỉ review | Test phủ các cookie đang có, và kiểm tra trên trình duyệt chỉ chạy local; cookie mới cần người đọc. |
| SEC-05 | chưa có | | chỉ review | Như SEC-02. |
| SEC-06 | quét secret; review infra | `.policy/gitleaks.toml` | chỉ review | Phạm vi token là một cài đặt ở nhà cung cấp, nằm ngoài repo. |
| OBS-01 | project `ServiceDefaults` | `backend/src/AriadnevFeed.ServiceDefaults` | chỉ review | Việc xuất dữ liệu được cấu hình trong code và kiểm bằng cách chạy stack. |
| OBS-02 | khẳng định riêng tư log trên luồng đăng nhập; review | `backend/tests/AriadnevFeed.Api.IntegrationTests/Identity/GitHubSignInFlowTests.cs` | chỉ review | Một dòng log tuỳ ý có chứa dữ liệu cá nhân hay không phụ thuộc vào ý nghĩa. |
| OBS-03 | test tích hợp khẳng định liveness công khai (`/v1/health`) và readiness quản trị nội bộ (`/v1/health/ready`) | `backend/tests/AriadnevFeed.Api.IntegrationTests/ApiHealthTests.cs`, `backend/tests/AriadnevFeed.Ingestion.IntegrationTests/HealthTests.cs` | chặn trước | |
| OBS-04 | test tích hợp xác minh liên kết trace span nhắn tin và thu thập; review | `backend/tests/AriadnevFeed.Ingestion.IntegrationTests/InboxDeliveryTests.cs`, `backend/tests/AriadnevFeed.Ingestion.IntegrationTests/Feed/FeedReadModelIntegrationTests.cs` | chỉ review | Đặt tên span là quy ước, chưa có analyzer nào trong stack hiện tại. |
| DEP-01 | job CI `licences` | `backend/tools/check-packages.sh`, `backend/tools/check-licences.sh`, `frontend/scripts/check-packages.sh` | chặn trước | |
| DEP-02 | kiểm gói đỏ khi có `VersionOverride`; restore khoá | `backend/tools/check-packages.sh`, `backend/.github/workflows/ci.yml` | chặn trước | |
| DEP-03 | cài đặt đóng băng trong CI | `frontend/.github/workflows/ci.yml` | chặn trước | |
| DEP-04 | không có | | chỉ review | Không có nguồn giấy phép máy đọc được cho ảnh, binary hay provider. |
| DEP-05 | Preset dùng chung của Renovate và cấu hình từng repo; `policy job` và bước kiểm CI `licences`; review | `renovate/default.json`, `renovate.json` ở mỗi repo | phát hiện sau / chỉ review | Renovate tự động hoá đề xuất theo luật chung, còn duyệt merge của chủ dự án (GIT-05), duyệt workflow (CORE-16) và cập nhật thủ công ảnh/binary vẫn cưỡng chế bằng review. |
| DOC-01 | `gate` kiểm các file bắt buộc | `scripts/check-conformance.sh` | chỉ review | Cổng chỉ kiểm file có tồn tại, không kiểm một tài liệu có nằm đúng thư mục theo chủ đề hay không. |
| DOC-02 | `check-docs-parity.sh` trong `policy job` và job `docs` | `.policy/check-docs-parity.sh` | chặn trước | |
| DOC-03 | không có | | chỉ review | Một thay đổi có mang tính kiến trúc hay không là phán đoán. |
| DOC-04 | job CI `docs` đếm dòng | `.github/workflows/ci.yml` | chặn trước | |
| AGENT-01 | không có | | chỉ review | Công cụ không thấy agent chọn skill nào. |
| AGENT-02 | không có | | chỉ review | Công cụ không thấy agent đã đọc gì. |
| AGENT-03 | `agent guard` từ chối cờ bỏ qua | `.policy/hooks/agent-guard.sh` | chỉ review | Hook chặn các cách bỏ qua đã biết; dừng lại để báo cáo là một hành vi. |
| AGENT-04 | sở hữu file trong plan | `plans/*/plan.md` | chỉ review | Như CORE-11. |
| AGENT-05 | hook git, `policy job`, `gate` | `.policy/lefthook-base.yml`, `.github/workflows/policy.yml` | phát hiện sau | |
