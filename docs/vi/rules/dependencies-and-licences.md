---
source: docs/rules/dependencies-and-licences.md
source_sha256: 7f706c04d8579ebcd5f450723b073da7a77f08da50cfb0eb572a4a22b8010f94
---
# Luật phụ thuộc và giấy phép

Nhóm DEP. Xây trên CORE-01 (giấy phép hai tầng) và CORE-09 (ghim phiên bản chính xác). Các danh sách bên dưới được gửi vào mỗi repo dưới `.policy/`: `licences-allowed.txt`, `licences-denied.txt`, `packages-denied.txt`.

| Mã | Luật | Lý do | Cưỡng chế bằng |
|---|---|---|---|
| DEP-01 | Kiểm mọi phụ thuộc theo danh sách cho phép và danh sách cấm, cả theo giấy phép (mã SPDX) lẫn theo tên gói. Gói nằm trong danh sách cấm theo tên bị từ chối ở mọi phiên bản, kể cả khi một bản cũ mang giấy phép dễ dãi. | Giấy phép của một bản cũ không làm nhánh còn được bảo trì trở nên dùng được. | Job CI `licences` ở `backend` và `frontend` (`check-packages.sh`, `check-licences.sh`). |
| DEP-02 | .NET: Central Package Management kèm lock file, và không có `VersionOverride` trong bất kỳ file project nào. | Mỗi gói một phiên bản, và restore không thể trôi. | `check-packages.sh` đỏ khi có `VersionOverride`; `dotnet restore --locked-mode` trong CI. |
| DEP-03 | pnpm được ghim qua trường `packageManager` và cài đặt chạy với lock file đóng băng. | Cùng một lần cài ở mọi máy và trong CI. | `pnpm install --frozen-lockfile` ở job CI `verify`. |
| DEP-04 | Giữ bảng bên dưới luôn mới cho các phụ thuộc không phải gói: ảnh container, công cụ dòng lệnh, provider và action, mỗi thứ kèm giấy phép. | Công cụ kiểm gói không thấy những thứ này, nên không gì khác sẽ phát hiện vấn đề giấy phép. | Review. Không có nguồn giấy phép máy đọc được cho ảnh, binary hay provider. |
| DEP-05 | Renovate đề xuất cập nhật cho NuGet, npm, GitHub Actions và provider OpenTofu từ preset dùng chung, mỗi nhóm một pull request vào `develop`; mọi PR từ Renovate đều phải qua cùng các bước kiểm và CORE-09, và chỉ được merge khi có sự đồng ý của chủ dự án (GIT-05); cập nhật workflow cần sự đồng ý của chủ dự án (CORE-16); ảnh container và công cụ ghim bằng checksum được cập nhật thủ công. | Cập nhật tự động giữ gói và provider luôn mới mà không làm yếu việc ghim chính xác, kiểm giấy phép hay duyệt của chủ dự án; nếu ứng dụng được lưu trữ không làm mới được lock file NuGet, git agent sinh lại chúng trên nhánh Renovate trước khi merge. | Preset dùng chung `renovate/default.json` và `renovate.json` ở mỗi repo, các bước kiểm policy và giấy phép trong CI, và review (GIT-05, CORE-16). |

## Danh sách giấy phép

Tầng thư viện (liên kết vào code của ta): MIT, Apache-2.0, BSD-2-Clause, BSD-3-Clause, ISC, PostgreSQL, MPL-2.0, Unlicense, Python-2.0, CC-BY-4.0, 0BSD, cặp Apache-2.0 WITH LLVM-exception, và OFL-1.1 cho file font cùng các gói chỉ phân phối chúng (ADR 0024; không mở tầng này cho code dưới giấy phép OFL). Tầng độc lập (dịch vụ và công cụ chạy riêng, không sửa): mọi giấy phép được OSI công nhận, cộng thêm BlueOak-1.0.0, CC0-1.0, CC-BY-4.0, 0BSD và cặp Apache-2.0 WITH LLVM-exception. Cấm ở cả hai tầng: thương mại, BUSL-1.1, SSPL-1.0, RSAL, SSAL và mọi giấy phép cấm dùng thương mại. `licences-allowed.txt` có phần `[library]` và phần `[standalone]`; một biểu thức có `OR` chỉ đạt khi có một vế thuộc tầng thư viện. Một giấy phép kèm ngoại lệ (`X WITH Y`) chỉ đạt khi chính cặp đó có một dòng riêng trong tầng; `Apache-2.0` đơn lẻ không cho phép `Apache-2.0 WITH Made-Up-Exception`, và cặp đó cũng không cho phép `Apache-2.0` đơn lẻ. Cặp `Apache-2.0 WITH LLVM-exception` đã được chủ dự án duyệt (2026-11-23) cho các gói toolchain WebAssembly của Bytecode Alliance mà bản build frontend dùng.

Danh sách cấm theo tên có một mục NuGet và một mục npm. Nó gồm MediatR, MassTransit, AutoMapper, FluentAssertions, SonarAnalyzer.CSharp và các gói cùng họ. File có mỗi dòng một tên dưới tiêu đề `[nuget]` hoặc `[npm]`; so khớp không phân biệt hoa thường; tên kết thúc bằng `*` khớp mọi gói có tên bắt đầu bằng phần văn bản trước dấu `*` (ví dụ `@syncfusion/*` khớp mọi gói trong scope đó), còn tên không có `*` phải khớp toàn bộ tên gói.

## Công cụ policy (không phải gói)

Phiên bản và checksum được tra ngày 2026-11-22 từ trang phát hành chính thức. Binary tải về được kiểm theo checksum ghi ở đây trước khi chạy.

| Mục | Phiên bản | Giấy phép | Dùng cho | Ghim |
|---|---|---|---|---|
| lefthook | 2.2.2 | MIT | git hook | Phiên bản formula Homebrew |
| gitleaks | 8.30.1 | MIT | quét secret | CI: `gitleaks_8.30.1_linux_x64.tar.gz` sha256 `551f6fc83ea457d62a0d98237cbad105af8d557003051f41f3e7ca7b3f2470eb` |
| actionlint | 1.7.12 | MIT | lint workflow | CI: `actionlint_1.7.12_linux_amd64.tar.gz` sha256 `8aca8db96f1b94770f1b0d72b6dddcb1ebb8123cb3712530b08cc387b349a3d8` |
| zizmor | 1.32.0 | MIT | lint bảo mật workflow | CI: `zizmor-x86_64-unknown-linux-gnu.tar.gz` sha256 `bb110cc765eca9cd7efb2e284a956be5974c60027b0970f16397d86208a9957b` |
| yq (mikefarah) | 4.54.3 | MIT | đọc YAML của workflow | CI: `yq_linux_amd64` sha256 `129534601871538efe0ba4c5e62a34fb1d5f469bcb975c4fddeb467d82974973` |
| jq | 1.8.2 | MIT | JSON trong hook và các bước kiểm | cài sẵn trên runner và trên máy làm việc |
| git-cliff | 2.14.2 | MIT OR Apache-2.0 | changelog | ghim tại nơi công cụ phát hành được thêm vào |
| actions/checkout | v7.0.1 | MIT | checkout trong CI | `3d3c42e5aac5ba805825da76410c181273ba90b1` |
| Renovate (ứng dụng lưu trữ) | 44.257.9 (CLI kiểm cấu hình); GitHub App lưu trữ | AGPL-3.0-only | cập nhật phụ thuộc tự động (dịch vụ độc lập) | preset dùng chung `renovate/default.json`; trình kiểm cấu hình ghim ở `renovate@44.257.9` |

Workflow `policy.yml` tự cài bốn binary CI từ URL và checksum đã ghim ở trên; nó không dùng script cài đặt.
