---
source: docs/adr/0035-run-ci-on-github-hosted-runners-in-public-repositories.md
source_sha256: 0604a228e4987e98ece16736b34b7a29f68203b2819c6e834d06d22bbc1000ae
---

# 0035 Chạy CI trên runner do GitHub host trong các repo công khai

## Trạng thái

Đã chấp thuận ngày 2026-12-13 theo sự đồng ý của chủ dự án, đưa ra trong phiên làm việc ngày 2026-12-13 (Asia/Saigon):

- `"tôi nghĩ là cứ public đi để dùng runner free của github"`
- sau khi được cho xem lịch sử của bốn repo sẽ lộ ra những gì: `"Chấp nhận, public cả 4 repo"`

Thay thế [ADR 0033](0033-run-ci-on-self-hosted-runners.md). Sửa đổi [ADR 0002](0002-use-four-repositories.md), [ADR 0003](0003-use-gitflow-and-github-pro.md) và [ADR 0016](0016-use-opentofu-with-r2-state.md), vốn mô tả các repo là riêng tư.

## Bối cảnh

[ADR 0033](0033-run-ci-on-self-hosted-runners.md) chuyển CI của bốn repo (`ariadnev-feed`, `ariadnev-feed-backend`, `ariadnev-feed-frontend` và `ariadnev-feed-infra`) sang các runner tự host dùng một lần trên máy ASUS, vì tài khoản cá nhân `bavanchun` đã dùng hết số phút runner do GitHub host dành cho repo riêng tư.

Máy ASUS được cài lại ngày 2026-12-04. Việc cài lại đã xoá toàn bộ hệ thống runner: người dùng `gh-runner`, Docker daemon rootless của nó, ảnh runner và dịch vụ dispatcher. Không còn runner nào được đăng ký trên bốn repo. Từ đó mọi job CI nằm trong hàng đợi cho tới khi GitHub huỷ, nên không pull request nào qua được check `required` và không thay đổi nào merge được.

Runner do GitHub host miễn phí cho repo công khai. Dựng lại hệ thống runner tự host sẽ khôi phục CI nhưng kéo theo lại sự phụ thuộc vào máy chủ, công việc bảo trì và các rủi ro còn lại đã ghi trong ADR 0033.

## Quyết định

- Chuyển cả bốn repo sang công khai. Chủ dự án đã chuyển chúng sang công khai ngày 2026-12-13. Các ruleset trên `main` và `develop` vẫn hoạt động, và workflow của pull request từ fork do người đóng góp lần đầu tạo cần được phê duyệt trước khi chạy.
- Chạy mọi job CI trên ảnh `ubuntu-24.04` do GitHub host (`runs-on: ubuntu-24.04`), ghi đúng tên thay vì nhãn thay đổi theo thời gian `ubuntu-latest`. Việc này áp dụng cho workflow policy dùng chung của workspace (`.github/workflows/policy.yml`), `ci.yml` của workspace và `ci.yml` của từng repo con.
- Không gắn runner tự host vào các repo này. Repo công khai chạy workflow từ pull request mà bất kỳ ai cũng mở được, nên runner tự host sẽ chạy mã không tin cậy trên máy của chủ dự án.
- Giữ nguyên hợp đồng CI: cùng tên job, cùng cấu trúc `policy` và `required`, và mọi action đều pin theo commit SHA đầy đủ.
- Cấu hình OpenTofu trong `infra/` khai báo các repo là công khai, để một lần apply sau không đưa chúng về riêng tư. Việc apply vẫn là thao tác của chủ dự án.
- Cổng kiểm tra tuân thủ của workspace yêu cầu mỗi repo là công khai.

### Phần bị lộ đã được chấp nhận

Trước khi đồng ý, chủ dự án đã được cho xem lịch sử công khai làm lộ những gì, và đã chấp nhận:

- tên thật và địa chỉ email cá nhân của chủ dự án trong thông tin tác giả commit;
- các tài liệu bằng chứng về lưu trữ và bảo mật, gồm địa chỉ tailnet và bố cục firewall của máy chủ;
- các kế hoạch, báo cáo và nhật ký lưu trong workspace.

Lần quét gitleaks trên toàn bộ lịch sử của bốn repo ngày 2026-12-13 không tìm thấy bí mật nào.

## Hệ quả

- CI chạy lại trên mọi pull request và push mà không phụ thuộc vào việc máy ASUS đang bật, không ngủ và có mạng.
- CI không còn dùng máy ASUS, nên người dùng runner, Docker daemon rootless, giới hạn tài nguyên của slot và dispatcher không được dựng lại. Sổ tay vận hành CI runner cùng các pin của ảnh runner và binary trên máy chủ cũng ngừng sử dụng.
- Mỗi lần chạy, job bắt đầu trên một ảnh GitHub sạch. Các công cụ do job tự tải về vẫn giữ bước kiểm tra checksum.
- Nội dung và lịch sử của các repo ai cũng đọc được. Các commit sau này phải tiếp tục coi repo là công khai: không có bí mật, không có dữ liệu cá nhân ngoài thông tin tác giả đã được chấp nhận, và không thêm chi tiết máy chủ ngoài những gì tài liệu lưu trữ đã ghi.

## Rủi ro còn lại

- **Ảnh host thay đổi:** `ubuntu-24.04` là ảnh do GitHub bảo trì và công cụ cài sẵn trong đó thay đổi theo thời gian. Một job dựa vào công cụ cài sẵn có thể hỏng mà repo không hề thay đổi. Job cần đúng phiên bản thì tự cài với pin và checksum.
- **Mô hình tự review khi công khai:** [ADR 0003](0003-use-gitflow-and-github-pro.md) yêu cầu xem lại mô hình dùng chung danh tính và không cần phê duyệt khi một repo trở thành công khai. Quyết định này không thay đổi mô hình đó. Người đóng góp bên ngoài không push được vào `main` hay `develop`, workflow của họ cần phê duyệt ở lần đóng góp đầu, và pull request từ fork chỉ nhận token chỉ đọc và không có bí mật. Thay đổi mô hình review vẫn là một quyết định riêng của chủ dự án.
- **Chi tiết máy chủ bị lộ:** tài liệu bằng chứng lưu trữ đã công khai mô tả bố cục mạng của máy ASUS. Máy chủ không dựa vào việc giữ bí mật thông tin đó; lớp bảo vệ của nó là các luật firewall, tunnel và cơ chế xác thực mà tài liệu mô tả.

## Phương án bị loại

- **Dựng lại hệ thống runner tự host của ADR 0033:** giữ repo riêng tư mà không tốn phí, nhưng kéo theo lại sự phụ thuộc vào máy chủ và công việc bảo trì, và CI ngừng cho tới khi dựng xong.
- **Trả tiền phút runner do GitHub host cho repo riêng tư:** giữ repo riêng tư, nhưng thêm một khoản phí định kỳ mà chủ dự án chọn không chịu.
- **Dùng `ubuntu-latest`:** chuyển sang bản Ubuntu mới mà repo không thay đổi, trái với luật pin chính xác phiên bản.

## Nguồn

- [ADR 0033 Chạy CI trên các runner tự host dùng một lần trên ASUS](0033-run-ci-on-self-hosted-runners.md)
- [ADR 0034 Lưu trữ AriadnevFeed trên ASUS](0034-host-ariadnevfeed-on-asus.md)
- [Luật quy trình Git](../rules/git-workflow.md)
- [Luật bảo mật](../rules/security.md)
