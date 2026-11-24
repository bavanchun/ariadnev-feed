---
source: docs/adr/0031-name-the-git-agent-as-the-only-main-merger.md
source_sha256: 7b91969dde6e6998e8938f504d92185e750efc5645167bce02ccd35bed423856
---

# 0031 Chỉ định agent git là bên duy nhất merge vào main

## Trạng thái

Đã chấp thuận ngày 2026-11-24 bởi chủ dự án. Sửa đổi [ADR 0003](0003-use-gitflow-and-github-pro.md).

Dòng quyết định: "Owner agreement 2026-11-24 10:15: amend GIT-04 as recommended (owner answered '3 ok')."

## Bối cảnh

Câu GIT-04 cũ "Agent không bao giờ merge vào `main`" chặt hơn CORE-05 và ADR 0003, vốn chỉ đòi chủ dự án đồng ý rõ ràng cho mỗi lần merge vào `main`. Câu đó không thể cưỡng chế. Chủ dự án và agent dùng chung tài khoản `bavanchun` (ADR 0003), ruleset của `main` không có bypass actor và không phân biệt được ai bấm merge, còn hook của agent chỉ chạy trong Claude Code trong khi agent git là Codex. Trên thực tế agent git đã chạy bản phát hành backend 0.2.0 (merge commit, tag có chú thích, merge ngược) theo ủy quyền cả giai đoạn. Một luật mà thực tế không theo sẽ làm yếu các luật còn lại.

## Quyết định

Thay câu đó bằng: chỉ agent git được merge vào `main`, và chỉ với pull request `release/x.y.z` hoặc `hotfix/x.y.z` mà phần mô tả trích lời đồng ý của chủ dự án cho repo và phiên bản đó (CORE-05). Không agent nào khác được merge vào `main`. Việc merge vào `develop` giữ nguyên.

Lời đồng ý của chủ dự án phải nêu rõ repo và phiên bản, ví dụ "agree to release frontend 0.2.0 into main". Có thể đồng ý trước, nhưng không bao giờ dưới dạng ủy quyền chung cho cả giai đoạn. Agent git chép lời đồng ý đó vào phần mô tả pull request phát hành hoặc hotfix.

## Hệ quả

Mỗi bản phát hành sau này cần một dòng đồng ý riêng của chủ dự án cho từng repo và từng phiên bản. Cổng phát hành là lời đồng ý được trích dẫn cộng với việc review phần mô tả pull request, và check `required` vẫn giữ. Không đổi hook, ruleset hay workflow. Gói policy không đổi: GIT-04 nằm trong `docs/rules/git-workflow.md`, và `policy/sync.sh` chỉ chép `docs/rules/00-core.md` vào `.policy/`.

## Phương án đã loại

- Giữ câu cũ và làm phát hành thủ công. Dễ nhầm cách merge hơn và vẫn không cưỡng chế được.
- Tài khoản bot riêng với yêu cầu duyệt. ADR 0003 đã loại phương án này.
- Giữ ủy quyền chung cả giai đoạn làm mặc định. Mâu thuẫn với CORE-05, vốn đòi lời đồng ý trong phiên làm việc.

## Nguồn

- [ADR 0003 Dùng GitFlow và GitHub Pro với tài khoản chung](0003-use-gitflow-and-github-pro.md)
- [Luật lõi](../rules/00-core.md) (CORE-05)
- [Luật quy trình Git](../rules/git-workflow.md)
