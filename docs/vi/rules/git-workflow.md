---
source: docs/rules/git-workflow.md
source_sha256: 808bf78100865eea0e03b9e8ba1fac5b87eb2094c4aa2872b0d6e8ad1981c1c1
---
# Luật quy trình Git

Nhóm GIT. Xây trên CORE-02 (tên nhánh), CORE-03 (commit) và CORE-04 (merge). Tiêu đề commit và pull request giới hạn ở 100 ký tự, được đo sau khi bỏ tối đa một hậu tố squash của GitHub ở cuối dòng (` (#<digits>)`) ([ADR 0030](../adr/0030-measure-the-commit-subject-limit-without-the-squash-suffix.md)). Việc merge vào `main` theo GIT-04 ([ADR 0031](../adr/0031-name-the-git-agent-as-the-only-main-merger.md)).

| Mã | Luật | Lý do | Cưỡng chế bằng |
|---|---|---|---|
| GIT-01 | Tách nhánh làm việc (`feature/*`, `bugfix/*`, `chore/*`, `docs/*`) và `release/x.y.z` từ `develop`; tách `hotfix/x.y.z` từ `main`. Mỗi nhánh kết thúc bằng một pull request, không bao giờ bằng merge local vào nhánh dùng chung. | Một vòng đời chung cho mọi repo giữ lịch sử dễ đọc và ruleset đơn giản. | Ruleset trên `main` và `develop`; kiểm tên nhánh; review. |
| GIT-02 | Lấy số phiên bản từ tên nhánh `release/x.y.z` hoặc `hotfix/x.y.z`. Gắn tag `vX.Y.Z` trên `main` sau khi merge bản phát hành. Không công cụ nào tự tính phiên bản. | Một cái tên do người viết là nguồn duy nhất; bộ tính phiên bản chỉ thêm một thứ có thể hỏng. | Kiểm tên nhánh; danh mục kiểm phát hành trong lộ trình. |
| GIT-03 | Sinh changelog bằng git-cliff lúc phát hành từ Conventional Commits. Không sửa tay. | Changelog sinh tự động không thể mâu thuẫn với lịch sử. | `cliff.toml` ở mỗi repo; review PR phát hành. |
| GIT-04 | Agent được tự merge pull request của mình từ nhánh làm việc vào `develop` khi CI xanh. Chỉ agent git được merge vào `main`, và chỉ với pull request `release/x.y.z` hoặc `hotfix/x.y.z` mà phần mô tả trích lời đồng ý của chủ dự án cho repo và phiên bản đó (CORE-05). Không agent nào khác được merge vào `main`. | Nhanh với việc thường ngày; chủ dự án giữ cổng phát hành qua lời đồng ý được trích dẫn, không qua cú bấm merge. | Hook của agent (hỏi) với `gh pr merge` vào `main`; ruleset đòi check `required`; review phần mô tả pull request. |
| GIT-05 | Chỉ merge pull request cập nhật phụ thuộc khi chủ dự án đồng ý. | Một bản cập nhật đổi thứ được phát hành và giấy phép ta mang (CORE-01). | Review; hook của agent chỉ hỏi với merge vào `main` nên luật này chỉ có review. |
| GIT-06 | Đổi policy dùng chung theo thứ tự: sửa `policy/` (hoặc `docs/rules/00-core.md`), chạy `policy/sync.sh .`, rồi cập nhật `POLICY_BUNDLE_SHA256` trong `.github/workflows/policy.yml`, tất cả trong một pull request của workspace. Sau khi merge, mỗi repo con mở một pull request chạy lại `sync.sh` từ SHA đã merge và nâng SHA ghim trong job `policy`. | Hằng số mã băm và gói phải đi cùng nhau, nếu không mọi pull request đều đỏ. | Job policy dùng chung (kiểm mã băm); cổng tuân thủ so từng repo với SHA nó ghim. |

## Vòng đời nhánh

```text
feature/* bugfix/* chore/* docs/*  --squash-->  develop
release/x.y.z                      --merge commit-->  main  --merge commit (merge ngược)-->  develop
hotfix/x.y.z                       --merge commit-->  main  --merge commit (merge ngược)-->  develop
```

`check-branch-name.sh <nguồn> [<đích>]` mã hoá bảng trên: vào `develop` thì nguồn là nhánh làm việc, `release/*`, `hotfix/*` hoặc `main`; vào `main` thì nguồn phải là `release/x.y.z` hoặc `hotfix/x.y.z`. Không có đích thì chỉ kiểm tên.

## Hợp đồng CI

Mỗi repo có `.github/workflows/ci.yml` thoả `check-ci-contract.sh <file workflow> <loại repo>`. Job policy dùng chung chạy nó dưới dạng `check-ci-contract.sh .github/workflows/ci.yml --repo <owner/name>` và đọc loại repo từ `.policy/repos.txt` theo tên repo đang gọi, nên bên gọi không tự chọn được loại yếu hơn. Các điều kiện:

- Sự kiện kích hoạt: `pull_request` và `push`, cả hai có `branches` chứa `develop` và `main`, và không có bộ lọc `paths` hay `paths-ignore` trên cả hai sự kiện. Danh sách `types` trên `pull_request`, nếu có, gồm `opened`, `synchronize` và `reopened` (và `ready_for_review` khi bật cổng bỏ qua PR nháp). Workflow có thể khai báo `concurrency` ở cấp cao nhất theo từng ref với `cancel-in-progress: true`.
- Job: mọi job mà `.policy/ci-required-jobs.txt` liệt kê cho loại repo (`dotnet`, `node`, `opentofu`, `workspace`) đều tồn tại.
- Job `policy` dùng `bavanchun/ariadnev-feed/.github/workflows/policy.yml@<SHA 40 ký tự>`. Ở repo workspace thì dùng `./.github/workflows/policy.yml`, vì workflow và gói nằm cùng repo. Job gọi cấp quyền `contents: read`. Workflow dùng chung vẫn nhận input `repo-kind` từ các bên gọi cũ và bỏ qua nó.
- Job `required` có `if: always()` (hoặc `if: always() && (github.event_name != 'pull_request' || github.event.pull_request.draft == false)` khi bật cổng bỏ qua PR nháp), danh sách `needs` chứa mọi job khác trong file, và đúng một bước chỉ có các khoá `name`, `env` và `run`. Bước đó chạy `echo "$VAR" | jq -e 'all(. == "success")'` (hoặc cùng lệnh với `printf '%s\n' "$VAR"`), với `VAR` đặt là `${{ toJSON(needs.*.result) }}` và là mục duy nhất trong `env`, nên đỏ trừ khi mọi kết quả đều là `success`:

```yaml
required:
  if: always()
  needs: [policy, build]
  runs-on: [self-hosted, ariadnev]
  permissions: {}
  steps:
    - name: Every job succeeded
      env:
        RESULTS: ${{ toJSON(needs.*.result) }}
      run: echo "$RESULTS" | jq -e 'all(. == "success")'
```

- Không job nào ngoài `required` có `if:` ở cấp job, ngoại trừ cổng chuẩn bỏ qua PR nháp `if: github.event_name != 'pull_request' || github.event.pull_request.draft == false`.
- `continue-on-error` không xuất hiện ở đâu trong workflow, và cả workflow lẫn job `required` đều không đặt `defaults.run.shell`.

Ruleset đòi check `required`. Vì chính pull request định nghĩa workflow của nó, GitHub không chặn được một pull request xoá hẳn job `policy`; việc đó do kiểm hợp đồng, hook của agent và cổng tuân thủ phát hiện (rủi ro còn lại đã chấp nhận, ghi trong hồ sơ quyết định).

## Gói policy

`policy/` trong workspace là nguồn. `policy/sync.sh <thư mục repo đích>` ghi `<đích>/.policy/` với đúng các file trong bảng của gói và không file nào khác, rồi ghi thêm hai file sinh ra:

- `CHECKSUMS`: mỗi file còn lại trong `.policy/` một dòng `<sha256>  <đường dẫn>`, sắp xếp bằng `LC_ALL=C`.
- `SOURCE`: `version=<policy/VERSION>` và `checksums_sha256=<sha256 của CHECKSUMS>`.

Mã băm gói là SHA-256 của `CHECKSUMS`. Job policy dùng chung tính lại từ các file thật (không tin `CHECKSUMS`) rồi so với `POLICY_BUNDLE_SHA256`, một hằng số `env` ở cấp workflow trong `.github/workflows/policy.yml`. Vì vậy sửa `.policy/` rồi sinh lại `CHECKSUMS` vẫn làm job đỏ.

`sync.sh` từ chối chạy khi `policy/` hoặc `docs/rules/` có thay đổi chưa commit trong workspace.
