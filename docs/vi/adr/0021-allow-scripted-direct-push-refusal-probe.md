---
source: docs/adr/0021-allow-scripted-direct-push-refusal-probe.md
source_sha256: 7e7c9f186bcd3c2b3f226c19aee311f24fa1f9b66eb69b5947bdbc35f72fec0e
---

# 0021 Cho phép dùng script kiểm tra việc từ chối push trực tiếp

## Trạng thái

Chủ dự án đã chấp thuận ngày 2026-11-23 trong phiên điều phối.

## Bối cảnh

Agent guard từ chối các lệnh push trực tiếp tự soạn vào `main` và `develop`. Cổng tuân thủ cần quan sát GitHub từ chối một lần push trực tiếp để xác minh cơ chế bảo vệ nhánh hoạt động trên máy chủ.

## Quyết định

[Script kiểm tra việc từ chối push](../../../scripts/probe-push-refusal.sh) là cách duy nhất agent được phép dùng để xác minh GitHub từ chối push trực tiếp. Agent guard tiếp tục từ chối các lệnh push trực tiếp tự soạn vào `main` và `develop`. Chạy script thủ công với repo đã được phép kiểm tra và chỉ chạy phép thử thật bên ngoài bộ kiểm thử và CI.

## Hệ quả

Script thử push một commit rỗng vào nhánh đã chọn. Ruleset bảo vệ nhánh của GitHub cưỡng chế yêu cầu pull request trên máy chủ và không có đối tượng nào được phép bỏ qua. Nếu GitHub chấp nhận push, script báo lỗi rõ ràng. Nếu thiếu ruleset áp dụng, một commit rỗng có thể lọt vào `develop` hoặc vào `main` nếu người chạy chọn rõ nhánh này. Dùng pull request để hoàn tác commit đó.

## Phương án đã loại

- Cho phép tự soạn lệnh thử push trực tiếp. Script đã qua duyệt giới hạn mỗi lần thử ở một nhánh và một commit rỗng.
- Dựa vào việc từ chối ở máy cục bộ. Việc từ chối trước khi yêu cầu đến GitHub khiến cơ chế cưỡng chế trên máy chủ chưa được xác minh.

## Nguồn

- [Quyết định dùng GitFlow và GitHub Pro](0003-use-gitflow-and-github-pro.md)
- [Giới hạn của agent guard](../rules/agent-workflow.md)
- [Tài liệu GitHub về ruleset bảo vệ nhánh](https://docs.github.com/en/repositories/configuring-branches-and-merges-in-your-repository/managing-rulesets/available-rules-for-rulesets#require-a-pull-request-before-merging)
