---
source: docs/rules/security.md
source_sha256: 086ef8bb7ac14de6a72731ba2d23db1b8cbf1a561ade129664c9d5d4bde36fec
---
# Luật bảo mật

Nhóm SEC. Áp dụng cho mọi repo trừ khi một dòng ghi khác.

| Mã | Luật | Lý do | Cưỡng chế bằng |
|---|---|---|---|
| SEC-01 | Quét secret bằng gitleaks ở hook pre-commit (file đã staged) và ở job policy dùng chung (toàn bộ lịch sử). | Secret bị bắt trước khi push thì không bao giờ tới remote (CORE-06). | `.policy/gitleaks.toml`; hook pre-commit; job policy. |
| SEC-02 | Khoá nhà cung cấp AI của người dùng được lưu mã hoá, không bao giờ ghi vào log và không bao giờ được API nào trả lại. | Khoá đó tiêu tiền của người dùng; lộ ra thì họ phải trả. | Review; test tích hợp khẳng định khoá không có trong phản hồi và log khi tính năng tồn tại. |
| SEC-03 | Các URL gọi ra ngoài từ máy chủ (nguồn feed và URL do người dùng nhập) đều không tin cậy. Chặn địa chỉ nội bộ, loopback, link-local, unique-local và dải dành riêng tại thời điểm kết nối cho yêu cầu đầu lẫn mọi bước chuyển hướng (SSRF), và cưỡng chế timeout kết nối, tổng timeout, giới hạn chuyển hướng và kích thước phản hồi. | Chuyển hướng feed hoặc endpoint AI tuỳ chỉnh có thể chĩa máy chủ vào mạng nội bộ hoặc làm cạn bộ nhớ. | `HttpFeedFetcherIntegrationTests` (phân loại `AddressGuard`, dự phòng Happy Eyeballs, chặn loopback/chuyển hướng, giới hạn 2 MiB chưa nén/đã nén, từ chối DTD), `IngestionConfigurationTests` (chặn `AllowPrivateAddresses=true` ngoài `Development`) và `IngestionPipelineIntegrationTests` trong `AriadnevFeed.Ingestion.IntegrationTests`; review với các client gọi ngoài tương lai. |
| SEC-04 | Cookie phiên và cookie đăng nhập phải là `HttpOnly`, `Secure`, `SameSite=Lax`, `Path=/` và dùng tiền tố `__Host-`. | Đóng các đường đánh cắp và request chéo trang thông thường (FE-03). | Thuộc tính cookie đăng nhập backend (`__Host-ariadnev-signin`) được xác minh bởi `GitHubSignInFlowTests` và `OAuthSecurityTests` trong `AriadnevFeed.Api.IntegrationTests`; test e2e cho cookie phiên BFF thuộc repo `frontend`. |
| SEC-05 | Chỉ thu dữ liệu hành vi khi có bản ghi đồng ý cho phiên bản điều khoản hiện tại; rút lại đồng ý thì dừng thu và xoá dữ liệu. | Luật dữ liệu cá nhân và kỳ vọng của người dùng. | Review; test tích hợp khi tính năng tồn tại. |
| SEC-06 | Token dùng cho hạ tầng bằng code có phạm vi hẹp nhất và có hạn. Chúng được truyền bằng tên biến môi trường và không bao giờ in ra. | Token IaC có thể đổi production; hãy giới hạn những gì một lần lộ làm được. | Review stack infra; quét secret (SEC-01). |

SEC-02 và SEC-05 mô tả các tính năng chưa tồn tại, nên vẫn chỉ cưỡng chế bằng review cho tới khi tính năng xuất hiện và thêm các test nêu trên. SEC-03 đã được cưỡng chế cho bộ tải feed RSS/Atom (`AddressGuard`, timeout kết nối 5 giây / tổng 20 giây / 3 chuyển hướng / giới hạn 2 MiB sau giải nén) và sẽ mở rộng cho endpoint AI tuỳ chỉnh khi bổ sung; bộ tải feed kết nối trực tiếp và bỏ qua các biến môi trường proxy (`UseProxy = false`), và việc điều hướng lưu lượng qua egress proxy về sau đòi hỏi một ADR vì các quy tắc kiểm tra địa chỉ sẽ phải chuyển sang proxy. SEC-04 được cưỡng chế với cookie đăng nhập backend trong `AriadnevFeed.Api.IntegrationTests`; kiểm tra cookie phiên BFF sẽ hạ cánh cùng BFF ở frontend.
