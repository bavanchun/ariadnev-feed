---
source: docs/roadmap/evidence/hp-hosting-plan-red-team-review.md
source_sha256: 5a7aefc2fc1adfc5d3d476c6b308e7a7fcc54680c188f90459475a0cc3422f85
---

# Rà soát red-team: host backend trên HP phía sau Cloudflare Tunnel

Ngày: 2026-11-24 (Asia/Saigon). Từ hp-fable-review-public-host gửi vchun-lead-hp.
Đã rà soát: `plan.md`, `phase-01` đến `phase-11`, `reports/plan-writer-report.md`, đối chiếu với lệnh của chủ dự án, cột mốc smoke, các quy tắc, backend `develop` (`2c32419`) và các kiểm tra chỉ đọc trên máy HP. Không thay đổi gì trên máy chủ hay trong bất kỳ repo nào.

## Kết luận

**READY_AFTER_FIXES** — 1 lỗi chặn, 13 lỗi lớn, 12 lỗi nhỏ.

Thiết kế vững: chỉ mở ra ngoài qua tunnel, mạng dữ liệu nội bộ, đọc vault khi có người trực, khởi động không cần vault, triển khai chỉ từ tag, sao lưu đã được kiểm chứng. Các phát hiện chủ yếu là dữ kiện sai về máy chủ, một cơ chế cốt lõi chưa được thử, và các chi tiết vận hành sẽ hỏng muộn (ở phase 10, khi chủ dự án đang chờ) hoặc gây hại cho production sau khi chạy thật. Tất cả đều sửa được trong văn bản kế hoạch và thử nghiệm ở phase 1; không phát hiện nào cần thiết kế mới.

## Các phát hiện

### Lỗi chặn

**F1. Dải mạng `edge` `10.250.0.0/24` không phân giải được DNS trên máy này, nên cloudflared không bao giờ kết nối được và API không tới được GitHub.**
- Ở đâu: `plan.md` mục Target runtime; `phase-05` yêu cầu 1 (mạng, `Hosting__TrustedProxyNetworks__0=10.250.0.0/24`); dòng dữ kiện trong `plan.md` "ufw installed but its state is unreadable without root".
- Vấn đề: dữ kiện sai, và trạng thái thật làm hỏng thiết kế. ufw đã được bật với mặc định `DROP` trên INPUT. Docker trên máy này gửi DNS của container tới máy chủ tại `172.17.0.1`, và ufw chỉ cho phép việc đó từ `172.16.0.0/12` và `192.168.0.0/16`. Container có mạng duy nhất (hoặc mặc định) là `10.250.0.0/24` sẽ bị chặn truy vấn DNS. cloudflared chỉ nằm trên `edge`; tuyến mặc định của API là `edge` vì `data` là mạng nội bộ. Lượt chạy riêng tư của Phase 5 sẽ không nhận ra (không có token tunnel, không có thông tin đăng nhập GitHub, ingestion nằm trên mạng `172.x`), nên lỗi sẽ chỉ lộ ở phase 10 sau khi chủ dự án đã làm O-4 và O-7.
- Bằng chứng (đều đọc được bởi mọi người): `/etc/docker/daemon.json` có `"dns": ["172.17.0.1"]`; `/etc/systemd/resolved.conf.d` có `DNSStubListenerExtra=172.17.0.1`; `/etc/ufw/ufw.conf` `ENABLED=yes`; `/etc/default/ufw` `DEFAULT_INPUT_POLICY="DROP"`; các tuple trong `/etc/ufw/user.rules` `allow udp 53 172.17.0.1 any 172.16.0.0/12 in` và `... 192.168.0.0/16 in` (chú thích `allow-docker-dns`).
- Cách sửa:
  1. Thay dòng dữ kiện bằng trạng thái ufw thật ở trên.
  2. Cấp cả bốn mạng các dải cố định trong `172.16.0.0/12` (ví dụ `edge` `172.30.250.0/24`), đối chiếu với `ip route` và các pool mặc định của Docker, rồi đổi `Hosting__TrustedProxyNetworks__0` theo. Dải cố định cũng ngăn Docker sau này chọn một pool `192.168.x` trùng với LAN (`192.168.1.0/24`).
  3. Thêm một bước thử nghiệm ở phase 1: từ một container trên dải `edge` dự kiến, phân giải và truy cập một tên công khai; từ một container trên mạng `internal`, chứng minh không làm được.
  4. Thêm vào bước 6 của phase 5 một kiểm tra DNS và đường ra tường minh từ bên trong mạng `edge` (`curl -sI https://github.com` với ảnh SDK), để lỗi không thể ẩn tới tận phase 10.

### Lỗi lớn

**F2. Compose secret lấy từ biến môi trường chưa được thử trong đúng dạng container mà kế hoạch dùng, và nhiều khả năng sẽ lỗi khi có `read_only: true`.**
- Ở đâu: `phase-01` bước 1 và 3; `phase-05` yêu cầu 1 ("`read_only: true`" cho api, ingestion, migrate, valkey, cloudflared; secret có nguồn `environment:`).
- Vấn đề: Compose không mount các secret lấy từ môi trường; nó chép chúng vào hệ thống tệp của container sau khi tạo. Root filesystem chỉ đọc sẽ từ chối bản chép đó ("container rootfs is marked read-only"). Thử nghiệm chỉ dò một container valkey mặc định, ghi được, chạy bằng root, nên sẽ báo "confirmed" cho một cơ chế mà các dịch vụ thật không dùng được. Toàn bộ thiết kế secret dựa vào điều này.
- Bằng chứng: [Diễn đàn Docker: secret với rootfs chỉ đọc](https://forums.docker.com/t/feature-request-ability-to-use-secrets-with-read-only-rootfs/145002); [docker/compose#10663](https://github.com/docker/compose/issues/10663) (secret từ môi trường và user của container).
- Cách sửa: bước 1 của phase 1 phải chạy phép dò với đúng dạng production: `read_only: true`, `cap_drop: [ALL]`, `no-new-privileges`, `user:` không phải root, trên ảnh `aspnet` chiseled đã ghim và ảnh cloudflared (cả hai không có shell: dùng secret như một tệp mà entrypoint buộc phải đọc, hoặc kiểm tra bằng `docker cp`/`docker inspect`, không bao giờ bằng cách in ra). Ghi lại chủ sở hữu và mode của tệp như user không phải root nhìn thấy. Nếu việc chép thất bại, nêu ngay phương án dự phòng trong kế hoạch: bỏ `read_only` trên các dịch vụ nhận secret (và nói rõ trong mô hình đe doạ), thay vì để phase 5 tự ứng biến. Cũng dò với 17 secret cùng lúc, trong đó có một cái 5 KB (một PKCS#12 base64), chứ không chỉ một giá trị ngắn.

**F3. Bước O-3 của chủ dự án sai về cách cấp quyền của `ak` hoạt động; các lượt triển khai sẽ dừng chờ phê duyệt thường xuyên hơn nhiều so với "một lần".**
- Ở đâu: `plan.md` O-3 ("once; again after a pacman update of docker"), dòng rủi ro 2; `phase-05` yêu cầu 4; `phase-07` yêu cầu 1.2 và bối cảnh.
- Vấn đề và bằng chứng (`ak secrets grant --help`, `approve --help`, `run --help`, ak 3.3.0-beta.3):
  - "Một quyền cho phép hết hạn sau 24h trừ khi --ttl hoặc --persist quy định khác", và câu trả lời mặc định trong `ak secrets approve` là "Allow for a while". Một lượt triển khai tuần sau lại cần phê duyệt.
  - Quyền được khoá theo secret, **project**, **dấu vân tay binary của tiến trình gọi** và mục đích. "Hai git worktree của cùng một repository là hai project." Phase 5, phase 7 và mỗi worktree `releases/<tag>` là các project khác nhau (hoặc slot `default` dùng chung), nên phê duyệt không được chuyển tiếp. Dấu vân tay của tiến trình gọi là binary của agent, thay đổi khi agent CLI cập nhật, không chỉ khi docker cập nhật.
  - 17 ref nghĩa là 17 lời nhắc phê duyệt, mỗi cái trả lời bằng một trong bốn phím. Có mã thoát 9: "tiến trình gọi đã tạo quá nhiều yêu cầu phê duyệt và đang trong thời gian chờ nguội". Thử nghiệm chỉ thử một ref.
  - Do đó O-3 không phải "đúng một lệnh hay một đường bấm": nó không nói nên chọn câu trả lời nào, cho bao nhiêu yêu cầu, hay rằng `/usr/bin/curl` cũng cần quyền (báo cáo người viết kế hoạch có nói, `plan.md` thì không).
- Cách sửa: phase 1 phải thử một lượt chạy 17 ref và ghi lại hành vi chờ nguội, slot project được dùng từ `~/srv/...`, và điều gì xảy ra khi cùng lệnh chạy từ thư mục thứ hai. Các script truyền `--project` và `--purpose` cố định. Viết lại O-3 với câu trả lời chính xác cho từng lời nhắc (xem câu hỏi 4 cho chủ dự án), và nêu đúng các tác nhân đòi phê duyệt lại: hết hạn, thư mục phát hành mới nếu slot theo worktree, agent CLI cập nhật, docker cập nhật. Tách quyền cho curl của `sign-in-check.sh` thành một bước riêng của chủ dự án.

**F4. Secret production được tạo và dùng ở phase 5, từ một script chưa review, với ảnh chưa review, trước khi chủ dự án trả lời Q2 và Q3.**
- Ở đâu: `phase-05` bước 4 đến 7; `plan.md` O-2 (đường dẫn script nằm trong worktree của phase 5); `plan.md` mục Open questions ("Q2, Q3 and Q5 must be answered before phase 10"); `phase-07` bước 3.
- Vấn đề: O-2 bắt chủ dự án chạy `provision-secrets.sh` từ một worktree chưa commit, trước khi lead review PR và trước CI. Nó sinh khoá ký và mật khẩu production. Các giá trị đó sau đó được nạp vào ảnh `dev-<sha>` build từ cùng worktree chưa merge, hai lần (phase 5 và 7). Khi đồng bộ đang bật, các giá trị rời HP ngay ở O-2, trong khi kế hoạch để câu hỏi đồng bộ (Q2) chờ tới phase 10. Điều này cũng trái với yêu cầu "chỉ cập nhật từ tag" cho bất cứ thứ gì giữ giá trị production.
- Cách sửa: phase 5 và 7 dùng một bộ diễn tập (`provision-secrets.sh --prefix ARIADNEV_REHEARSAL_ --environment development`, compose project `ariadnev-feed-rehearsal`), xoá khi kết thúc phase 7. Chuyển O-2 cho ref production sang phase 10, chạy từ `~/srv/ariadnev-feed/source` tại tag `v0.3.0`. Dời hạn trả lời Q2 và Q3 thành "trước O-2".

**F5. Sau khi chạy thật, chính các lệnh dọn dẹp và rollback của kế hoạch sẽ xoá database production.**
- Ở đâu: `phase-05` bước 7 và mục Rollback (`docker compose -p ariadnev-feed down -v`); `phase-07` bước 4 và mục Rollback; `phase-11` dòng rủi ro 1 (bài kiểm thử khởi động lại thất bại đẩy worker quay về sửa lỗi backend); `plan.md` "each stops every container it started".
- Vấn đề: diễn tập và production dùng chung tên project `ariadnev-feed`. Bất kỳ lần chạy lại một bước của phase 5 hay 7 sau phase 10 (sửa lỗi, hotfix, đường xử lý khi bài khởi động lại thất bại) đều chạy `down -v` trên các volume đang dùng. Không có gì cơ học ngăn lại: `policy/hooks/agent-guard.sh` hoàn toàn không có luật docker nào. Các worker còn có thói quen chứng minh "còn 0 container", điều nay mâu thuẫn với một stack phải luôn chạy.
- Cách sửa: tên project `ariadnev-feed` chỉ được `deploy-release.sh`, `rollback.sh` và các unit dùng. Mọi lượt test, diễn tập và worker dùng tên project khác, và các script từ chối `down -v` trên project production. Thêm một dòng vào runbook và `PROTOCOL-HP.txt`: không bao giờ chạy `docker compose down`, `docker volume rm/prune` hay `docker system prune --volumes` trên HP mà không có lead. Xin chủ dự án một luật guard (câu hỏi 6 cho chủ dự án).

**F6. Mô hình đe doạ nói container bị xâm nhập không thể với ra ngoài stack; trên máy này nó với được tới LAN gia đình và có thể cả tailnet.**
- Ở đâu: dòng rủi ro trong `plan.md` "A compromised API container reaches host services through the bridge gateway"; bảng "attacker reach" ở yêu cầu 1 của `phase-08` ("not the host, given ufw and no published ports"; cloudflared "edge network only").
- Vấn đề: INPUT của ufw chỉ bảo vệ máy chủ. Lưu lượng chuyển tiếp từ container do `DOCKER-USER` điều khiển, và các luật cài ở đây trả về (cho phép) mọi thứ có nguồn là địa chỉ riêng. Nên `api`, `ingestion` và `cloudflared` mở được kết nối tới `192.168.1.0/24` (trang quản trị router tại `192.168.1.1`, mọi thiết bị trong nhà) và, qua `tailscale0`, nhiều khả năng tới các máy khác của chủ dự án với tư cách node HP. Cùng đường đó cho phép bất kỳ ai kiểm soát tài khoản Cloudflare công bố một thiết bị LAN qua tunnel bằng cách thêm một route. Bộ chống SSRF của ứng dụng (`AddressGuard.cs`, vốn có chặn các dải này) không giúp được gì khi mã đã chạy trong container.
- Bằng chứng: `/etc/ufw/after.rules`: `-A DOCKER-USER -j RETURN -s 10.0.0.0/8`, `-s 172.16.0.0/12`, `-s 192.168.0.0/16`; route `192.168.1.0/24 dev wlo1`.
- Cách sửa: thêm một bước của chủ dự án (sudo, một lệnh lead viết sau khi thử nghiệm xác nhận) chèn luật drop vào `DOCKER-USER` cho kết nối mới từ các dải của stack tới `192.168.0.0/16`, `10.0.0.0/8`, `100.64.0.0/10` và `169.254.0.0/16`, với ngoại lệ DNS tới `172.17.0.1:53`. Thêm một kiểm tra ở phase 5 từ bên trong mỗi mạng (`curl -m 3 http://192.168.1.1/` phải thất bại). Sửa bảng tầm với và phần rủi ro tồn dư của ADR. Nếu chủ dự án từ chối luật này, ADR phải nói thẳng rằng một vụ xâm nhập container sẽ phơi bày mạng gia đình.

**F7. Bước tường lửa máy chủ O-8 dựng trên dữ kiện sai và bỏ sót thứ thật sự đang mở.**
- Ở đâu: `plan.md` O-8, dòng dữ kiện 4; `phase-08` yêu cầu 2 và mục Validation.
- Vấn đề: ufw đã bật với mặc định từ chối (xem F1), và không có luật nào cho phép cổng 22, nên SSH đã đóng trên LAN. O-8 phần lớn lặp lại trạng thái hiện tại. Thứ đang mở cho mọi người trong LAN là LocalSend (`allow tcp/udp 53317 0.0.0.0/0`, cả trong `user6.rules`), mà kế hoạch không hề nhắc. Tailscale thường chấp nhận mọi lưu lượng tailnet trong chuỗi riêng đứng trước ufw, nên "SSH chỉ trên `tailscale0`" do ACL của tailnet quyết định, không phải luật ufw; chưa ai kiểm tra điều này. Phase 8 cũng chỉ phụ thuộc phase 1 nhưng các kiểm tra của worker lại cần "stack riêng tư từ phase 5 đã khởi động", mà phase 5 đã gỡ bỏ.
- Cách sửa: để bước đầu tiên của chủ dự án là chỉ đọc: `sudo ufw status verbose && sudo iptables -S INPUT | head -20 && sudo iptables -S DOCKER-USER`. Viết O-8 từ kết quả đó (nhiều khả năng: xoá hai luật 53317 nếu không cần LocalSend, giữ luật DNS, thêm luật của F6). Nêu trong bản đánh giá ai có thể tới HP qua tailnet. Tách phase 8: mô hình đe doạ và bước của chủ dự án sau phase 1; kiểm tra container và mạng chuyển sang phase 10 (hoặc cho phase 8 phụ thuộc stack diễn tập của phase 7).

**F8. Giới hạn tần suất khoá theo IP client không phù hợp với backend được BFF gọi.**
- Ở đâu: quyết định trong `plan.md` "Rate limits in the API (per client IP …)"; `phase-03` yêu cầu 7 (công khai 120 mỗi 60 s, đăng nhập 20 mỗi 60 s bao gồm `/v1/connect/token`).
- Vấn đề: FE-02 quy định trình duyệt không bao giờ gọi backend; Workers BFF gọi, kể cả mọi lần đổi code và mọi lần làm mới token 15 phút một lần. API thấy địa chỉ nào cho một subrequest của Worker thì chưa xác định được: Cloudflare ghi rằng subrequest khác zone dùng một địa chỉ chung cố định, còn cùng zone thì địa chỉ client lấy từ một header mà Worker sửa được. Hoặc mọi người dùng chung một bucket (20 lần gọi token mỗi phút cho cả sản phẩm), hoặc khoá là một giá trị do BFF kiểm soát. Kế hoạch chỉ thử lưu lượng curl trực tiếp.
- Bằng chứng: `docs/rules/frontend.md` FE-02; [Tài liệu header HTTP của Cloudflare](https://developers.cloudflare.com/fundamentals/reference/http-headers/) (CF-Connecting-IP trong subrequest của Worker).
- Cách sửa: quyết định cách khoá ngay và ghi vào ADR. Khuyến nghị: `/v1/connect/authorize` và callback GitHub (điều hướng trình duyệt) theo IP client; `/v1/connect/token`, `/revoke` và `/userinfo` theo `client_id` đã xác thực với ngưỡng cao hơn nhiều; các tuyến REST theo token subject khi có bearer token hợp lệ, nếu không thì theo IP. Khoá client IPv6 theo `/64`. Thêm ghi chú ở phase 10 rằng phải đo lại giới hạn khi BFF chạy thật, và đưa điểm còn mở vào ghi chú bàn giao frontend.

**F9. Việc xoay vòng không được thiết kế: "rotation is a redeploy" sai với năm secret, và chứng chỉ hết hạn mà không có đường đi tiếp.**
- Ở đâu: dòng rủi ro 3 trong `plan.md` ("Rotation is a redeploy"); `phase-05` yêu cầu 3 (`--rotate`, hiệu lực 730 ngày); `phase-02` yêu cầu 2 ("certificate rotation is still open"); `phase-03` yêu cầu 3 và 4.
- Vấn đề:
  - Mật khẩu superuser và ứng dụng của Postgres cùng user RabbitMQ chỉ được áp dụng khi volume dữ liệu được khởi tạo lần đầu. Đổi giá trị trong vault rồi triển khai lại sẽ để mật khẩu cũ trong database và làm hỏng chuỗi kết nối.
  - Một chứng chỉ Data Protection mới không giải mã được vòng khoá hiện có trừ khi chứng chỉ cũ vẫn được đăng ký để giải mã; chứng chỉ mã hoá mới làm vô hiệu mọi refresh token đang còn hiệu lực; chứng chỉ ký mới làm hỏng việc xác thực ID token cho tới khi khoá cũ rời khỏi giai đoạn chồng lấn trong JWKS.
  - OpenIddict từ chối khởi động khi không có chứng chỉ ký hay mã hoá nào đã đăng ký còn hiệu lực. Sau 730 ngày API sẽ dừng ở lần khởi động lại kế tiếp.
  - Dòng 54 của ADR 0027 đòi xoay chứng chỉ trước lưu lượng production; kế hoạch hoãn lại mà không sửa câu đó.
- Bằng chứng: `IdentityServiceExtensions.cs` `ApplyCredentials` (mỗi loại một chứng chỉ, không hỗ trợ chứng chỉ trước đó); `IdentityServices.cs` (`PersistKeysToDbContext`, một vòng khoá duy nhất); ADR 0027 mục 6.
- Cách sửa: phase 3 nhận một danh sách cho mỗi chứng chỉ (hiện tại cộng trước đó) và đăng ký chứng chỉ Data Protection trước đó chỉ để giải mã. `provision-secrets.sh --rotate` cho mật khẩu database hay broker phải chạy `ALTER ROLE` / `rabbitmqctl change_password` tương ứng trước. Runbook có mục xoay vòng đã được thử cho từng loại secret; phase 10 diễn tập một lần xoay mật khẩu và một lần chuyển chứng chỉ trên stack diễn tập. Thêm kiểm tra hạn chứng chỉ vào timer host-audit hằng tuần (báo lỗi 60 ngày trước khi hết hạn). Sửa ADR 0027 một cách tường minh.

**F10. Triển khai và rollback có thể chạy migration mà không có bản sao lưu, và rollback sau migration dựa vào một quy ước không quy tắc nào nêu ra.**
- Ở đâu: `phase-07` yêu cầu 1.4 ("If the stack runs, call `backup.sh`"), 1.5, 1.8, yêu cầu 2, dòng rủi ro 2.
- Vấn đề:
  - Nếu stack đang dừng (diễn tập công tắc ngắt, sau một lượt triển khai thất bại, sau `systemctl --user stop`), bản sao lưu bị bỏ qua và migration vẫn chạy trên volume đầy dữ liệu. DATA-04 đòi sao lưu trước mọi thay đổi schema.
  - Rollback tự động khởi động lại bản phát hành cũ trên schema mới. "Migration theo quy ước là chỉ bổ sung" không xuất hiện trong quy tắc nào (DATA-03 trong `data-and-messaging.md` không nói vậy) và không có gì kiểm tra.
  - Ở lần triển khai đầu tiên không có tag trước đó, nên chính rollback tự động thất bại với trạng thái không rõ ràng.
  - Không có gì dừng API trong lúc quyết định khôi phục, và rollback không bao giờ tự khôi phục bản dump trước triển khai, điều này đúng, nhưng người vận hành không được chỉ cách quyết định.
- Cách sửa: sao lưu bất cứ khi nào volume `pg-data` tồn tại (nếu cần thì chỉ start postgres); từ chối migrate khi không có bản dump đã kiểm chứng từ lượt chạy này. Ghi vào `state/` xem lượt triển khai có áp dụng migration không. Rollback sau đó in một trong hai đường tường minh: "không áp dụng migration: an toàn" hoặc "đã áp dụng migration: bản cũ chỉ chạy được trên schema mới nếu ghi chú phát hành nói migration tương thích ngược; nếu không thì chạy `restore.sh <pre-deploy dump>`". Định nghĩa lỗi ở lần triển khai đầu là "dừng stack, giữ volume, thoát khác 0". Thêm kỳ vọng mở rộng-rồi-thu gọn vào runbook và đề xuất nó với chủ dự án thành một quy tắc DATA.

**F11. Phase 3 làm cổng tuân thủ của workspace đỏ cho tới khi frontend đồng bộ lại, và kế hoạch coi đó là việc làm sau.**
- Ở đâu: `phase-03` yêu cầu 7 và phần bàn giao; `phase-10` bước 13; mục Validation của `phase-11` (`bash scripts/check-conformance.sh`).
- Vấn đề: cổng này so sánh từng byte `openapi/v1.json` của frontend với `origin/develop` của backend. Khai báo `429` làm tài liệu thay đổi, nên kể từ khi merge phase 3, mọi kiểm tra kết thúc của workspace và frontend đều lỗi "Frontend OpenAPI bytes differ", kể cả validation của chính phase 11 và công việc không liên quan của nhóm trên Mac.
- Bằng chứng: `scripts/check-conformance.sh` dòng 211 đến 240; `frontend/openapi/SOURCE` có `source=backend`.
- Cách sửa: đưa PR `api:sync` của frontend thành một bước tường minh ngay sau khi merge phase 3 (thứ tự của API-09), do Vchun-Lead phụ trách, và liệt kê nó là phụ thuộc của phase 9 và 11. Báo cho Vchun-Lead trước khi phase 3 bắt đầu.

**F12. Job CI C2 không chạy được các test mà kế hoạch đưa vào.**
- Ở đâu: `phase-07` yêu cầu 7; `phase-05` yêu cầu 7; `phase-06` yêu cầu 6 và Validation; Validation của `phase-07`.
- Vấn đề: `deploy/hp/tests/run.sh` gọi `provision-secrets.sh --backend memory`, vốn cần binary `ak`; runner của GitHub không có, và cài nó sẽ là một công cụ ghim mới kèm một dòng giấy phép. Test sao lưu kéo và chạy ảnh pgvector, trái với "không có mạng". `systemd-analyze --user verify` lỗi trên mọi unit có đường dẫn `ExecStart` không tồn tại (`%h/srv/ariadnev-feed/current/...`), đúng là trường hợp trong CI và trên HP ở phase 6 và 7 sau khi dọn dẹp.
- Cách sửa: tách bộ test: `run.sh --static` (shellcheck, `compose config`, khẳng định về digest và cổng, test tag trên repository giả lập) chạy trong CI; `run.sh --host` (ak, container, unit) chỉ chạy trên HP và đầu ra của nó đưa vào nội dung PR. Kiểm tra unit trên một thư mục gốc tạm với các tệp thực thi giả. Nói rõ điều này trong mô tả C2 trước khi chủ dự án đồng ý.

**F13. Công tắc ngắt công khai bị lượt triển khai hoặc rollback kế tiếp âm thầm hoàn tác.**
- Ở đâu: `phase-05` yêu cầu 4 ("`--profile public` if the tunnel token exists"); `phase-07` yêu cầu 3 (`install-units.sh` enable hai unit của stack), yêu cầu 4.
- Vấn đề: sau `systemctl --user disable --now ariadnev-feed-tunnel.service`, bất kỳ `deploy-release.sh` hay `rollback.sh` nào cũng khởi động lại cloudflared (token vẫn còn) và enable lại unit. Rollback tự động cũng vậy. Chủ dự án tin API đang offline trong khi không phải.
- Cách sửa: một tệp trạng thái duy nhất, `state/public-enabled`, chỉ do hai lệnh trong runbook ghi (`tunnel-on`, `tunnel-off`). `compose-up.sh`, unit tunnel và `install-units.sh` đều đọc nó. Thêm trường hợp này vào bài diễn tập ở phase 10: bật công tắc ngắt, rồi triển khai lại, health công khai vẫn phải thất bại.

**F14. Biến HP thành máy chủ hướng Internet sẽ phơi bày toàn bộ vault đồng bộ của chủ dự án, điều kế hoạch chưa cân nhắc.**
- Ở đâu: dòng dữ kiện 3 trong `plan.md`; Q2 trong báo cáo người viết kế hoạch (chỉ xét giá trị production chảy sang thiết bị khác).
- Vấn đề: đồng bộ chạy cả hai chiều. HP đã giữ 428 mục đồng bộ trong một keyring không mật khẩu, mọi tiến trình của user đó đều đọc được, và user đó nằm trong `docker`. Một vụ xâm nhập tới được user trên máy chủ (thoát container, một feed độc hại khai thác parser cộng F6, một tác vụ agent bị đầu độc) sẽ lấy được mọi secret của mọi dự án mà chủ dự án có, không chỉ của sản phẩm này.
- Bằng chứng: `ak secrets sync status --json`: `enabled: true`, `items: 428`.
- Cách sửa: đưa vào rủi ro tồn dư của ADR và tài sản của mô hình đe doạ, kèm lựa chọn tường minh của chủ dự án (câu hỏi 1 cho chủ dự án). Điều này củng cố lý do cho user dịch vụ riêng ở Q3.

### Lỗi nhỏ

**F15. URL healthcheck của API bị host filtering từ chối.** `phase-05` đặt `AllowedHosts=feed-api.ariadnev.com;localhost` và dò `http://127.0.0.1:8081/...`; Host `127.0.0.1` không được phép, nên phép dò nhận `400` và dịch vụ không bao giờ healthy. `HealthEndpoints`/`MapReadinessEndpoint` cũng đòi cổng trong Host phải là cổng quản trị. Cách sửa: dò `http://localhost:8081/v1/health/ready` (yêu cầu 9 của phase 3 đã giả định `localhost`).

**F16. Chi tiết về unit và lần triển khai đầu.** `install-units.sh` enable nhưng không bao giờ start, nên `is-active` ở bước 5 của phase 10 thất bại; thêm `start` sau `compose-up.sh`. Unit của stack ghi cứng hai tệp `-f` trong khi `compose-up.sh` sinh thêm tệp ghi đè thứ ba cho secret tuỳ chọn; để thử nghiệm thử `docker compose -p ariadnev-feed start` hoàn toàn không có `-f` (lấy project từ label), nhờ đó loại câu hỏi về tệp và môi trường khỏi đường khởi động.

**F17. Phase 3 và 7 quá lớn cho một worker.** Phase 3 có chín yêu cầu và mười ba integration test trên cả hai host trong 1,5 ngày, gồm cả một thay đổi hợp đồng API. Tách thành proxy và hosting (1, 5, 6, 9), secret và chứng chỉ (2, 3, 4, cộng F9), giới hạn tần suất và header thử thách (7, 8). Phase 7: chuyển `sign-in-check.sh` và timer host-audit sang phase riêng.

**F18. Các bước của chủ dự án chưa chính xác.** O-6 đổi thiết lập toàn zone ("Always Use HTTPS", TLS tối thiểu) ảnh hưởng mọi hostname trên `ariadnev.com`; nói rõ hoặc giới hạn bằng một luật cho đúng một hostname. O-14 có thể tranh chấp với BFF đang chạy nếu `feed.ariadnev.com/auth/callback` đã tồn tại (BFF sẽ thấy code trước); dùng một kiểm tra một lần với một code mới và nói rõ thất bại nghĩa là gì. O-1 không nêu yêu cầu chính xác nào. Bảng liệt kê O-16 trước O-15, và O-15 (cần trước phase 4) gắn vào phase 2 mà không có hạn.

**F19. Chỉ tin cloudflared, không tin cả dải `edge`.** Cấp cho cloudflared địa chỉ cố định và đặt `Hosting:TrustedProxyNetworks` thành `/32` đó. Với `/24`, mọi tiến trình trên máy chủ (qua gateway của bridge) có thể giả mạo `X-Forwarded-For` và `X-Forwarded-Proto`.

**F20. Thiếu thiết lập Compose cho một máy chạy database.** `stop_grace_period` cho postgres (mặc định 10 s của Docker rồi SIGKILL ở mỗi lần dừng và tắt máy), `shm_size` cho postgres (mặc định 64 MB), `oom_score_adj` để kernel không chọn postgres trước khi một lượt build của worker làm cạn bộ nhớ, và `DOTNET_gcServer=0` cho container ingestion 384 MiB.

**F21. Dung lượng đĩa có một mục tăng không giới hạn.** Mỗi lượt triển khai build hai ảnh; cache BuildKit không bao giờ được dọn. Thêm `docker builder prune --filter until=…` vào bước 1.9. Đĩa không phải rủi ro trước mắt (còn trống 201 GB trên 237 GB).

**F22. Thiếu các dữ kiện về laptop.** HP là máy xách tay (pin `BAT0`, loại chassis 10) chỉ dùng Wi-Fi (`wlo1`). Hiện công tắc nắp máy bị bỏ qua, không có daemon idle nào chạy và tiết kiệm điện Wi-Fi đang tắt, nên máy sẽ không ngủ; nhưng không có gì trong kế hoạch kiểm tra hay giữ trạng thái đó. Thêm ba kiểm tra vào `preflight.sh` và timer host-audit, và nêu Wi-Fi cùng pin trong rủi ro sẵn sàng của ADR.

**F23. Biên bộ nhớ sau khi chạy thật mỏng và swap che mất nó.** Hiện nay: còn 4,1 GiB khả dụng khi các agent đang chạy và chưa có stack; swap là zram cộng một swapfile (14 GiB, swappiness 150). Khi có stack (dự kiến 1,6 GiB), một lượt Testcontainers của worker hoặc cổng kiểu phase 9 (AppHost, thêm khoảng 1,5 GiB) sẽ đẩy máy vào swap, và độ trễ của API công khai đi theo. Kế hoạch nói "vẫn vừa" mà không có con số. Cách sửa: ghi `MemAvailable` đo được ở phase 10, đặt luật cho HP "không chạy AppHost hay build ảnh khi cổng phát hành hoặc triển khai đang chạy", và tăng ngưỡng 1,5 GiB của preflight nếu đỉnh build ở phase 4 cho thấy cần.

**F24. Hai rủi ro tồn dư từ đường cơ sở không được đưa vào ADR.** Ghi chú hosting của smoke (access token đã thu hồi vẫn dùng được tới 15 phút) và việc tunnel, route cùng luật cache của Cloudflare được tạo thủ công thay vì qua OpenTofu (ADR 0016; Giai đoạn 9 vẫn ghi "IaC được duyệt đã được áp dụng").

**F25. Rollback phụ thuộc vào các ảnh mà bất kỳ `docker image prune -a` nào cũng xoá.** `rollback.sh` đòi các ảnh trước đó phải tồn tại; cho nó build lại từ worktree của bản phát hành khi thiếu.

**F26. Vài bổ sung nhỏ ngoài phạm vi không ai yêu cầu.** `CREATE EXTENSION vector` lúc khởi tạo (smoke nói không gì cần nó), `Vary: Authorization` trên các thử thách, và kiểm tra 2FA O-16. Tất cả đều rẻ và biện hộ được; liệt kê chúng trong nội dung PR để chủ dự án thấy.

## Các khẳng định đã kiểm chứng là đúng

- Cả bảy ảnh được ghim: tag và digest chỉ mục khớp với MCR và Docker Hub hôm nay. .NET `10.0.15` / SDK `10.0.404` (phát hành 2026-11-10) là bản mới nhất; digest asset của shellcheck `v0.11.0` khớp.
- `v0.2.0` không chạy được phía sau proxy: không có forwarded header, bảo mật transport của OpenIddict chỉ bị tắt ở Development, gRPC và health của ingestion gắn vào loopback (`Program.cs`, `IdentityServiceExtensions.cs`, `IngestionHost.cs`).
- Vòng khoá Data Protection hiện chưa được mã hoá (`IdentityServices.cs`); provider GitHub bị gỡ khi không có thông tin đăng nhập; web client secret là bắt buộc ngoài Development.
- Redirect URI production đã là giá trị mặc định trong `appsettings.json`; không cần CORS.
- Cookie đăng nhập là `__Host-`, luôn `Secure`, `SameSite=Lax`; nó hoạt động phía sau điểm kết thúc TLS vì trình duyệt chỉ thấy HTTPS.
- Readiness chỉ được phục vụ trên listener quản trị và trả 404 ở nơi khác; OpenAPI và Scalar chỉ được map ở Development.
- Bộ chống SSRF chặn các dải riêng, CGNAT (tailnet), link-local và dải dành riêng ngay lúc kết nối, đồng thời tắt redirect và proxy (`AddressGuard.cs`, `IngestionServices.cs`).
- Bảng lịch sử migration là `__ef_migrations` theo từng schema, đúng như phase 6 giả định.
- Cloudflare nối địa chỉ đang kết nối vào `X-Forwarded-For`, nên "ngoài cùng bên phải, một hop" là client thật với lưu lượng trực tiếp. Universal SSL phủ một cấp tên miền phụ. Đường dẫn trên trang quản trị "Networking > Tunnels" và "Routes > Add route > Published application" là hiện hành.
- `ak` hỗ trợ `--value=-`, `--expires-at`, `--kind`, `--environment`, `--force`, `--backend memory`, không giới hạn kích thước giá trị, dựng lại môi trường của tiến trình con và từ chối shell.
- Linger đã bật; `docker.service` đã enable; user nằm trong `docker`; root dùng LUKS.
- Tên nhánh, tiêu đề PR (đều dưới 100 ký tự, không có mã), quy tắc squash và merge commit, cách xử lý CORE-05 và GIT-04 ở phase 9, tài liệu EN+VI và hai mục CORE-16 được nêu đúng. Lộ trình đã liên kết tới các kế hoạch, nên dòng trạng thái của phase 2 theo tiền lệ.
- Độ phủ: mọi gạch đầu dòng của lệnh và cả bảy khoảng trống của smoke đều ứng với một phase. Ba sai lệch (hostname, `v0.3.0` trước, cập nhật thủ công thay vì không người trực) được đánh dấu là Q1, Q5 và Q4.

## Chưa kiểm chứng

- Liệu việc chép Compose secret có thật sự lỗi dưới `read_only` trên Compose 5.6.1, liệu container có tới được các máy tailnet, và Tailscale xếp thứ tự luật của nó so với ufw thế nào. Lượt rà soát này không được chạy container và không có sudo. F1, F2, F6 và F7 nêu bước thử nghiệm hoặc kiểm tra của chủ dự án để làm rõ từng điểm.
- API thấy địa chỉ nào cho một subrequest của Worker (F8). Cần BFF đã triển khai.

## Câu hỏi chỉ chủ dự án trả lời được

1. **HP giữ toàn bộ vault đồng bộ của bạn (428 mục) và trở thành máy hướng Internet. Giữ nguyên như vậy?** Khuyến nghị: chấp nhận cho giai đoạn riêng tư, ghi vào ADR, và trước khi mở công chúng thì chuyển việc host sang một user dịch vụ riêng (Q3) có tài khoản không gắn vault đồng bộ.
2. **Q2, giá trị production đồng bộ ra các thiết bị khác của bạn.** Khuyến nghị: quyết định trước O-2, không phải trước phase 10. Chấp nhận đồng bộ web client secret (Mac cần nó cho BFF); giữ phần còn lại chỉ trên HP nếu thử nghiệm tìm ra cách, nếu không thì chấp nhận và ghi lại.
3. **Một luật tường lửa ngăn container của stack với tới LAN gia đình và tailnet (F6), và đóng cổng LocalSend (F7).** Khuyến nghị: đồng ý cả hai; lead viết một lệnh duy nhất sau khi có kết quả trạng thái chỉ đọc.
4. **Cách trả lời 17 lời nhắc phê duyệt (F3).** Khuyến nghị: chọn "Allow for a while" ở mỗi lượt triển khai. Cách này giữ bạn trong vòng quyết định ở mọi bản phát hành và tránh quyền truy cập thường trực; "Allow until revoked" tiện nhưng cho mọi phiên agent quyền dùng vĩnh viễn các giá trị production.
5. **Khoá giới hạn tần suất khi BFF chạy thật (F8).** Khuyến nghị: cách chia trong phần sửa của F8.
6. **Một luật guard hỏi trước mọi lệnh docker có thể xoá container hoặc volume của project production (F5).** Đây là thay đổi gói chính sách (GIT-06). Khuyến nghị: đồng ý, làm thành một PR workspace riêng sau phase 2.
7. **Thời hạn chứng chỉ và xoay vòng (F9).** Khuyến nghị: 730 ngày kèm quy trình chuyển đổi đã được thử và cảnh báo hết hạn, làm trong kế hoạch này, vì ADR 0027 đã đòi điều đó trước lưu lượng production.
8. **O-6 đổi thiết lập HTTPS cho cả zone `ariadnev.com`.** Khuyến nghị: đồng ý nếu không gì trên zone cần HTTP thuần; nếu không thì giới hạn vào đúng một hostname.
9. **Q1, Q3, Q4, Q5, Q8, Q9, Q10 của báo cáo người viết kế hoạch.** Tôi đồng ý với các khuyến nghị của báo cáo. Q9 (bản sao lưu ngoài máy) và Q10 (kiểm tra uptime từ bên ngoài) nên được lên lịch trước khi mở công chúng, không để ngỏ vô thời hạn.
