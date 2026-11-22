---
source: docs/rules/security.md
source_sha256: 191656560407a890ade71fdb46cd2e762b19b15c4f97823e4eb7cfc560fc4377
---
# Luật bảo mật

Nhóm SEC. Áp dụng cho mọi repo trừ khi một dòng ghi khác.

| Mã | Luật | Lý do | Cưỡng chế bằng |
|---|---|---|---|
| SEC-01 | Quét secret bằng gitleaks ở hook pre-commit (file đã staged) và ở job policy dùng chung (toàn bộ lịch sử). | Secret bị bắt trước khi push thì không bao giờ tới remote (CORE-06). | `.policy/gitleaks.toml`; hook pre-commit; job policy. |
| SEC-02 | Khoá nhà cung cấp AI của người dùng được lưu mã hoá, không bao giờ ghi vào log và không bao giờ được API nào trả lại. | Khoá đó tiêu tiền của người dùng; lộ ra thì họ phải trả. | Review; test tích hợp khẳng định khoá không có trong phản hồi và log khi tính năng tồn tại. |
| SEC-03 | URL do người dùng nhập là không tin cậy. Chặn địa chỉ nội bộ và loopback (SSRF), và giới hạn thời gian kết nối, tổng thời gian và kích thước phản hồi. | Endpoint AI tuỳ chỉnh cho phép người dùng chĩa server vào mạng nội bộ của ta. | Review; test tích hợp với các địa chỉ bị chặn khi tính năng tồn tại. |
| SEC-04 | Cookie phiên là `HttpOnly`, `Secure`, `SameSite=Lax` và dùng tiền tố `__Host-`. | Đóng các đường đánh cắp và request chéo trang thông thường (FE-03). | Test e2e về thuộc tính cookie khi đăng nhập tồn tại. |
| SEC-05 | Chỉ thu dữ liệu hành vi khi có bản ghi đồng ý cho phiên bản điều khoản hiện tại; rút lại đồng ý thì dừng thu và xoá dữ liệu. | Luật dữ liệu cá nhân và kỳ vọng của người dùng. | Review; test tích hợp khi tính năng tồn tại. |
| SEC-06 | Token dùng cho hạ tầng bằng code có phạm vi hẹp nhất và có hạn. Chúng được truyền bằng tên biến môi trường và không bao giờ in ra. | Token IaC có thể đổi production; hãy giới hạn những gì một lần lộ làm được. | Review stack infra; quét secret (SEC-01). |

SEC-02 đến SEC-06 mô tả các tính năng chưa có ở giai đoạn nền móng nên chưa test nào chạy được. Mỗi luật chỉ có review cho tới khi tính năng của nó xuất hiện, và pull request của tính năng đó phải thêm test nêu ở dòng của nó.
