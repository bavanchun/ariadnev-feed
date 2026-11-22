---
source: README.md
source_sha256: d94aeb9cfb267e2f8f17e4e894de547d6089656cfd3b0a9eaa423270d8dcd6d3
---

# AriadnevFeed

AriadnevFeed là bảng tin dành cho lập trình viên bằng tiếng Việt và tiếng Anh, giúp tìm kho mã, bản phát hành và bài viết kỹ thuật. Sản phẩm đang được phát triển cho [feed.ariadnev.com](https://feed.ariadnev.com).

## Kho mã

| Kho mã | Đường dẫn cục bộ | Mục đích |
|---|---|---|
| [Workspace](https://github.com/bavanchun/ariadnev-feed) | `.` | Bộ luật, policy, kế hoạch và công cụ dùng chung |
| [Backend](https://github.com/bavanchun/ariadnev-feed-backend) | `backend/` | API và thu thập dữ liệu bằng .NET |
| [Frontend](https://github.com/bavanchun/ariadnev-feed-frontend) | `frontend/` | Ứng dụng web TanStack Start |
| [Hạ tầng](https://github.com/bavanchun/ariadnev-feed-infra) | `infra/` | OpenTofu và cấu hình quản trị GitHub |

[Danh sách kho mã](../../../.policy/repos.txt) xác định các kho cần clone và đường dẫn cục bộ.

## Bắt đầu

Cài Git, [GitHub CLI](https://cli.github.com/) và [Lefthook](https://lefthook.dev/). Dùng tài khoản GitHub có quyền truy cập cả bốn kho.

```bash
gh auth login
gh repo clone bavanchun/ariadnev-feed -- --branch develop
cd ariadnev-feed
bash scripts/bootstrap.sh
```

Bootstrap clone các kho còn thiếu trên nhánh `develop` và cài hook ở những kho đã có `lefthook.yml`. Các bản checkout hiện có được giữ nguyên. Cuối cùng, bootstrap chạy [doctor](../../../scripts/doctor.sh) để báo công cụ nào cần cài hoặc kích hoạt. Xem [phiên bản công cụ policy](../rules/dependencies-and-licences.md#công-cụ-policy-không-phải-gói) và các file phiên bản được nêu trong kết quả.

## Kiểm tra workspace

```bash
bash scripts/doctor.sh
bash scripts/check-conformance.sh
```

Cả hai lệnh trả mã `0` khi đạt, `1` khi có vi phạm, và `2` khi thiếu điều kiện kiểm tra và không có vi phạm. Mỗi dòng kiểm tra tuân thủ có kết quả riêng. Hãy cài các phụ thuộc của kho con theo hướng dẫn thiết lập của từng kho. Hãy fetch `origin` trong từng bản checkout trước khi kiểm tra để các mục lịch sử và API dùng tham chiếu nhánh từ xa mới nhất. Cổng kiểm tra cũng đọc thông tin nhánh và ruleset từ GitHub qua `gh`.

Theo mặc định, các script dùng workspace chứa chúng. Khi chạy từ bản checkout khác, hãy đặt `WORKSPACE_ROOT` trỏ tới workspace cần kiểm tra.

Bắt đầu với [luật cốt lõi](../rules/00-core.md), rồi xem [mục lục tài liệu](../README.md) để tìm luật theo chủ đề, kiến trúc, quyết định và lộ trình.

[English](../../../README.md)
