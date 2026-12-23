# D11 — Terms/Privacy v3 cho Community synthetic local

**C13** • Hai bản v3 hiện được trình bày cho Owner qua M07 trong instance D11 riêng. Chỉ Owner xác nhận bằng thao tác chủ động. D10 vẫn dùng v2. [D11 C12–C14 evidence and runbook](PHASE_D11_C12_C14.md).

**Owner đã duyệt nguyên văn v3 cho D11 synthetic.** Hai version `local-test-terms-2026-12-22-v3` và `local-test-privacy-2026-12-22-v3` chỉ áp dụng trong Backend test instance riêng trên loopback và PostgreSQL test. Các phần trích dẫn bên dưới giữ nguyên nội dung đã duyệt. Harness chỉ đọc v3 và kiểm tra từ chối khi thiếu bằng chứng. Chưa công bố cho người dùng, chưa ghi consent v3. D10 v2 giữ nguyên. Phần so sánh cuối tài liệu ghi nhận trạng thái lúc đề xuất.

## Toàn văn Điều khoản đề xuất — `local-test-terms-2026-12-22-v3`

> **LINGOLENS — Điều khoản thử nghiệm nội bộ tại máy local**
>
> Phiên bản: `local-test-terms-2026-12-22-v3`. Người vận hành: **Quang Hoàng – Nhà phát triển dự án cá nhân LINGOLENS.** Kênh liên hệ nội bộ: **Trao đổi trực tiếp với Quang Hoàng trong quá trình kiểm thử local.** Không công bố số điện thoại hoặc email cá nhân; địa chỉ email synthetic không phải địa chỉ hỗ trợ.
>
> Môi trường này chỉ dành cho người vận hành trưởng thành được Owner cho phép. Chỉ đăng ký Account thử và sử dụng dữ liệu synthetic, ảnh synthetic hoặc dữ liệu có quyền sử dụng phù hợp cho development/test nội bộ. Không dùng dữ liệu người dùng thật, dữ liệu cá nhân hoặc nội dung nhạy cảm trong các ca thử. Account thử D9, D10 và D11 có phạm vi dữ liệu, thao tác và mục tiêu xóa riêng; việc chấp nhận Điều khoản không cấp quyền xóa hoặc truy cập Account khác.
>
> Chức năng thử nghiệm có thể không ổn định. Flutter debug, Backend, PostgreSQL và Mailpit hoạt động trong cấu hình local đã kiểm tra. AI/TTS dùng fixture được duyệt; không bật Cloud AI/TTS, Push/Email production, billing hoặc provider trả phí. Kết quả fixture không chứng minh chất lượng hoặc readiness production.
>
> Khi bắt đầu đăng ký, Backend kiểm tra mật khẩu với dịch vụ HIBP Pwned Passwords miễn phí trên Internet. Backend gửi qua HTTPS chỉ năm ký tự đầu của mã băm SHA-1 của mật khẩu, không gửi mật khẩu dạng rõ, toàn bộ mã băm, email hoặc tên Account. Nếu kiểm tra không khả dụng hoặc mật khẩu không đạt chính sách, đăng ký dừng; quy tắc an toàn mật khẩu không được bỏ qua.
>
> **Phạm vi Community D11:** Chỉ sau khi Owner duyệt riêng Quy tắc Cộng đồng hiện hành và các gate Backend/B8, những Account synthetic D11 được phép dùng nội dung chữ synthetic về học ngôn ngữ trong test database tách biệt. Nội dung đã được chấp nhận có thể hiển thị cho các Account thử đủ điều kiện khác trong cùng cộng đồng ngôn ngữ trên Backend test instance giới hạn loopback. Đây là chia sẻ nội bộ giữa các Account thử, **không phải quyền đăng công khai trên Internet hoặc trong ứng dụng production/dev đang dùng Account học tập hiện có**. Không dùng ảnh UGC/Avatar trong đợt này. Không tự động chia sẻ ảnh Camera, Vocabulary, Collection, XP hoặc lịch sử học; không đưa dữ liệu người thật hoặc thông tin nhạy cảm vào nội dung.
>
> Community chỉ dành cho Account ACTIVE có phiên hợp lệ, Learning Environment đang hoạt động, khai báo từ 18 tuổi và hành động chấp thuận riêng đối với đúng phiên bản Quy tắc Cộng đồng đã công bố. Khai báo tuổi, chấp thuận Điều khoản này hoặc xác nhận đã đọc Thông báo quyền riêng tư không tự cấp quyền Community. Khi Rules thay đổi, phải xem và chấp thuận lại. Khi kiểm duyệt hoặc báo cáo chưa hoạt động đúng, Community vẫn bị đóng.
>
> Bài viết/bình luận synthetic có thể ở trạng thái chờ, bị từ chối hoặc bị ẩn; người vận hành không được coi nội dung Pending là đã hiển thị. Chức năng báo cáo/chặn chỉ được dùng theo các route được duyệt; một báo cáo không tự đình chỉ Account. Chỉ nhân sự có thẩm quyền được kiểm chứng riêng mới đưa ra quyết định kiểm duyệt. Nếu gặp nội dung không an toàn trong test, dừng ca thử và trao đổi trực tiếp với Quang Hoàng; kênh này không thay cho quy trình report production.
>
> Người vận hành tự đọc toàn bộ Điều khoản và Thông báo quyền riêng tư hiện hành trước khi xác nhận. Chấp nhận Điều khoản và xác nhận đã đọc Thông báo là hai hành động riêng. Sau đó, nếu Community được mở, người vận hành tự đọc và chấp thuận riêng Quy tắc hiện hành trước lần truy cập đầu tiên. Không tự chọn sẵn hoặc suy ra bất kỳ hành động chấp thuận nào từ đăng nhập, khai báo tuổi hoặc bản v2 trước đây. Nếu version thay đổi trước khi hoàn tất đăng ký hoặc truy cập Community, phải xem và xác nhận bản mới theo đúng mục đích.
>
> Không dùng Account thử để đăng nội dung công khai, kết nối Community ra Internet hoặc gửi email ra ngoài. Khi phát hiện sai Account, quyền truy cập ngoài phạm vi hoặc dữ liệu thật, dừng thử và trao đổi trực tiếp với Quang Hoàng. Xóa Vocabulary, Collection, Environment, UGC hoặc Account chỉ thực hiện theo phê duyệt mục tiêu và lifecycle riêng; giao diện local không hứa hẹn xóa backup/provider đã Deferred.

## Toàn văn Thông báo quyền riêng tư đề xuất — `local-test-privacy-2026-12-22-v3`

> **LINGOLENS — Thông báo xử lý dữ liệu cho thử nghiệm nội bộ local**
>
> Phiên bản: `local-test-privacy-2026-12-22-v3`. Người vận hành: **Quang Hoàng – Nhà phát triển dự án cá nhân LINGOLENS.** Kênh liên hệ nội bộ để hỏi, xem, sửa hoặc yêu cầu xóa dữ liệu thử: **Trao đổi trực tiếp với Quang Hoàng trong quá trình kiểm thử local.** Không công bố số điện thoại/email cá nhân; email synthetic không phải địa chỉ hỗ trợ.
>
> Mục đích xử lý: kiểm thử đăng ký và xác minh Account synthetic, phiên đăng nhập, Profile/tuổi, Calendar/Timezone, Environment, Library, Study/Progress và các luồng local được Owner duyệt riêng. Riêng D11, chỉ sau khi các gate được duyệt, xử lý bài viết/bình luận synthetic, quan hệ Like/Bookmark/Block, báo cáo và quyết định kiểm duyệt thử trong test database tách biệt để kiểm tra quyền truy cập, hiển thị và xóa. Chỉ người vận hành trưởng thành được Owner cho phép sử dụng. Mỗi Account thử tách biệt; không dùng dữ liệu Account học tập hiện có, Account D9 hoặc D10 làm đối tượng Community D11 nếu chưa được duyệt riêng.
>
> Dữ liệu dự kiến từ D10 vẫn gồm email synthetic nhận OTP qua Mailpit local; tên hiển thị synthetic; mật khẩu do người vận hành nhập và giá trị bảo vệ Backend lưu; OTP, flow secret và phiên tạm thời; dữ liệu học synthetic; ảnh fixture synthetic và metadata kỹ thuật tối thiểu khi luồng ảnh được duyệt. D11 bổ sung **chỉ nội dung chữ synthetic** của Post/Comment, ID Account/Environment gốc, phiên bản nội dung, trạng thái hiển thị, tương tác, quan hệ chặn và metadata tối thiểu của report/decision. Không dùng ảnh UGC/Avatar hoặc dữ liệu thật trong D11 local. Mật khẩu, OTP, flow secret, token và bằng chứng nhạy cảm không được lưu trong evidence hoặc log. Trước khi chia sẻ ảnh chụp màn hình kiểm thử, người vận hành phải che trường nhạy cảm.
>
> Nơi xử lý: Flutter debug trên thiết bị kiểm thử khi được duyệt, NestJS/PostgreSQL/Mailpit trên máy local; Community D11 chỉ tại Backend test instance giới hạn loopback và PostgreSQL test database riêng. Nội dung chữ synthetic đã được chấp nhận có thể được Account thử đủ điều kiện khác cùng ngôn ngữ nhìn thấy trong phạm vi test này; reporter identity và bằng chứng staff chỉ dành cho người có thẩm quyền. Không đăng UGC ra Internet, không gửi ảnh/nội dung tới Cloud Moderation/AI/TTS, không dùng FCM/APNs hay email production. Backup local nếu có phải kiểm kê riêng trước khi tuyên bố đã xóa hoàn toàn.
>
> Ngoại lệ kết nối Internet của luồng đăng ký vẫn là HIBP Pwned Passwords: Backend tính SHA-1 từ mật khẩu sau khi người vận hành nhập, gửi qua HTTPS chỉ năm ký tự đầu của mã băm và so khớp phần còn lại tại Backend. HIBP không nhận mật khẩu dạng rõ, toàn bộ mã băm, email hoặc tên Account từ request; dịch vụ có thể thấy IP đường ra và User-Agent kỹ thuật. Theo thông tin HIBP đã kiểm tra cho bản D9, web server log có thể được giữ tối đa 31 ngày. Pwned Passwords được HIBP công bố miễn phí, không cần API key hoặc billing cho lookup này. Nếu kiểm tra thất bại, Backend dừng đăng ký. Community D11 không tạo một yêu cầu HIBP riêng.
>
> Quyền truy cập Community phụ thuộc Account/phiên ACTIVE, Learning Environment đang hoạt động, khai báo đủ tuổi, version Quy tắc hiện hành và hành động chấp thuận riêng. Chỉ nội dung đã được chấp nhận và còn hiệu lực mới hiển thị cho Account thử đủ điều kiện; các bản Pending/Rejected, dữ liệu học riêng tư, email, tuổi và bảo mật Account không trở thành public Profile. Chặn có hiệu lực hai chiều trong Community; report không tự đình chỉ Account. Khi một điều kiện mất hiệu lực, Backend từ chối quyền đọc/ghi mới.
>
> Thời hạn lưu/xóa: UGC bị xóa mất quyền hiển thị ngay khi yêu cầu hợp lệ được chấp nhận và active cleanup tối đa 24 giờ. Report/REVIEW chưa quyết định với target còn sống tối đa 90 ngày từ lúc tạo; audit sau quyết định tối đa 90 ngày hoặc sau xóa target tối đa 180 ngày, lấy mốc sớm hơn. Inbox và deletion receipt 30 ngày đúng phạm vi C6.4; Account active deletion tối đa 7 ngày và ưu tiên khi xung đột. Thời hạn Camera và backup áp dụng đúng Retention Matrix. Provider retention và khả năng xóa mọi bản sao vẫn Deferred/chưa được chứng minh. Owner phải duyệt riêng mọi mục tiêu xóa trong development database; thông báo này không tuyên bố dữ liệu đã được xóa.
>
> Khi nội dung hoặc version Terms/Privacy đổi, bản mới phải được trình bày đầy đủ và người vận hành xác nhận lại bằng hành động riêng theo contract trước khi áp dụng cho Account liên quan. Account đã chấp thuận v2 không tự được coi là đã chấp thuận v3. Community Rules có version và hành động chấp thuận riêng; xác nhận đã đọc Privacy không cấp quyền Community, xử lý ảnh Cloud hoặc bất kỳ mục đích tùy chọn nào.

## Khác biệt so với D10 v2 và gate kích hoạt

| Nội dung | D10 v2 đang duyệt | D11 v3 đề xuất |
|---|---|---|
| UGC | Cấm Account thử đăng nội dung công khai; chưa mô tả chia sẻ Community | Chỉ cho phép nội dung **chữ synthetic** trong test database giữa Account thử được duyệt, khi tất cả gate riêng đạt; vẫn cấm đăng Internet/public runtime |
| Dữ liệu | Identity và learning synthetic | Thêm Post/Comment, trạng thái, tương tác, Block và report/audit tối thiểu; không dùng media UGC/Avatar |
| Người nhìn thấy | Account học riêng biệt | Chỉ Account synthetic đủ điều kiện cùng ngôn ngữ trong test instance; reporter/staff evidence vẫn riêng tư |
| Consent | Terms acceptance + Privacy acknowledgement riêng tại I01/I05 | Hai hành động đó phải áp dụng đúng v3 cho Account D11 mới; Rules acceptance là **hành động thứ ba**, không suy từ v2, đăng nhập hay khai báo tuổi |
| Retention | C6.4 chung | Nêu rõ UGC 24h, REPORT/REVIEW 90/180d, Account 7d; không tuyên bố backup/provider đã xóa |

**Khả thi hiện tại:** Backend config `AUTH_TERMS_VERSION`/`AUTH_PRIVACY_VERSION` và Flutter Register vẫn dùng v2; I01/I05 kiểm tra version. Chưa có luồng reaccept Terms/Privacy cho Account đã tạo, M07/M08 chưa có HTTP và Community Rules runtime đang `null`. Vì vậy phê duyệt văn bản v3 **không phải** phê duyệt thay config đang chạy. Khuyến nghị dùng Account D11 mới trong test instance độc lập sau khi chính văn bản, cách hiển thị, hành động xác nhận và các route/gate được Owner duyệt. Không nâng Account v2 lên v3 bằng DB update, script consent giả hoặc chỉ đổi biến môi trường. Việc đổi policy version ở Backend/Flutter và chạy thử HIBP/Mailpit cần increment riêng với TDD và Owner approval.

**Đối chiếu HIBP chính thức, 2026-12-22:** [Pwned Passwords API](https://haveibeenpwned.com/API/v3) xác nhận range lookup dùng tiền tố hash năm ký tự và miễn phí, không cần subscription/API key; [HIBP Privacy Policy](https://haveibeenpwned.com/Privacy) mô tả web server log tối đa 31 ngày, có thể gồm IP và User-Agent. Các chi tiết này chỉ mô tả ngoại lệ I01 hiện có, không thêm kết nối Internet cho Community.
