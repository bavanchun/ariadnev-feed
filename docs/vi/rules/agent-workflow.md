---
source: docs/rules/agent-workflow.md
source_sha256: 57b44633eac28ddc5d794c47330cce7fbd4a5fe1ce45bc51da84aa032f47f02c
---
# Luật quy trình cho agent

Nhóm AGENT. Áp dụng cho mọi AI agent làm việc ở bất kỳ repo nào của workspace. Con người cũng có thể theo.

| Mã | Luật | Lý do | Cưỡng chế bằng |
|---|---|---|---|
| AGENT-01 | Dùng skill `ak-*` phù hợp với loại việc (bảng bên dưới). Tra tài liệu hiện hành bằng `ak-docs-seeker` trước khi ghim phiên bản của bất kỳ thư viện nào, và dùng `ak-debug` trước khi sửa một lỗi mà nguyên nhân chưa được chứng minh. | Skill mang quy trình đã được kiểm; đoán mò lặp lại lỗi cũ. | Review. Công cụ không thấy được agent chọn skill nào. |
| AGENT-02 | Đọc luật trước khi đổi bất cứ thứ gì: `AGENTS.md`, rồi `.policy/core.md`, rồi các file chuyên đề mà nhiệm vụ chạm tới (bản giao việc nêu tên chúng). | Luật đọc sau khi làm xong là phải làm lại. | Review. |
| AGENT-03 | Khi bị chặn, dừng lại và báo cáo: đã thử gì, hỏng ở đâu, cần gì. Không tìm đường vòng qua một luật, một điều kiện tiên quyết còn thiếu hay một bước kiểm bị đỏ. | Đường vòng giấu vấn đề khỏi người có thể sửa nó (CORE-13). | Hook của agent từ chối các cờ bỏ qua; còn lại bằng review. |
| AGENT-04 | Ở trong phạm vi nhiệm vụ. Không mở rộng phạm vi, không refactor code lân cận hay thêm tính năng không ai yêu cầu. Báo các cải tiến dưới dạng gợi ý (CORE-11). | Phình phạm vi va chạm với việc chạy song song và với review. | Sở hữu file trong plan; review. |
| AGENT-05 | Công cụ không có hook của Claude Code vẫn theo cùng các luật. Giới hạn bằng máy duy nhất của nó là hook git, CI và cổng tuân thủ. | Hook của agent là tính năng của Claude Code; luật thì không. | Hook git, job policy dùng chung, cổng tuân thủ. |

## Bản đồ skill

| Việc | Skill |
|---|---|
| Worktree tách biệt | `ak-worktree` |
| Viết hay cập nhật tài liệu, `AGENTS.md`, `CLAUDE.md` | `ak-docs`, `ak-folder-context` |
| Phiên bản thư viện hay công cụ, tài liệu API hiện hành | `ak-docs-seeker` |
| Lỗi chưa rõ nguyên nhân | `ak-debug` |
| Sửa lỗi | `ak-fix` |
| Chạy test | `ak-test`, `ak-web-testing` |
| Review trước khi merge | `ak-code-review` |
| Commit, push, pull request | `ak-git`, `ak-github` |
| Secret, hook, review bảo mật | `ak-security`, `ak-vault` |
| Lập kế hoạch | `ak-plan`, `ak-brainstorm` |
| API backend, dịch vụ, dữ liệu | `ak-backend-development`, `ak-databases` |
| Giao diện frontend | `ak-frontend-development`, `ak-frontend-design`, `ak-ui-styling` |
| Deploy và hạ tầng | `ak-devops`, `ak-deploy` |

Bộ `ak` không có skill cho .NET. Việc backend dựa vào các luật backend và tài liệu chính thức.

## Giới hạn của hook agent

`.policy/hooks/agent-guard.sh` được nối vào `.claude/settings.json` và hỏi hoặc từ chối với các lệnh rủi ro (merge vào `main`, push ép, bỏ qua hook, sửa `.policy/`, sửa một workflow đã tồn tại). Nó chỉ có tác dụng trong Claude Code. Một lệnh viết sao cho mẫu của hook không nhìn thấy, hoặc một công cụ khác, thì không bị nó chặn; CI và cổng tuân thủ vẫn bắt kết quả sau đó. Giới hạn này là một rủi ro còn lại đã ghi nhận.

Agent guard từ chối các lệnh push trực tiếp tự soạn vào `main` và `develop`. Agent chỉ được xác minh việc từ chối trên máy chủ bằng [script được chấp thuận trong ADR 0021](../adr/0021-allow-scripted-direct-push-refusal-probe.md).
