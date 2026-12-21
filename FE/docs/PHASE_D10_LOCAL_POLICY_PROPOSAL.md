# D10 local Terms and Privacy proposal — Owner decision required

**Status: Draft, not active.** This text broadens the Owner-approved [D9 local policy](PHASE_D9_LOCAL_TEST_POLICY_DRAFT.md) from one named D9 Account to adult-operated, synthetic D10 registration tests. Proposed versions are `local-test-terms-2026-12-21-v2` and `local-test-privacy-2026-12-21-v2`. The Backend local configuration remains on the D9 versions until Owner approves this complete text, both versions and the presentation flow. This proposal is not a production policy or M07 publication.

**Decision requested:** approve or revise both complete texts, exact version IDs, and use only for development/test by the approved adult operator. After approval, show both complete texts and version IDs before I01, record separate human Terms acceptance and Privacy acknowledgement, compare active Backend versions before I01 and I05, and stop on a mismatch. No app code may silently preselect consent or reuse actions from a prior attempt. No Account or data is created by this document.

## Proposed local Terms — `local-test-terms-2026-12-21-v2`

> **LINGOLENS — Điều khoản thử nghiệm nội bộ tại máy local**
>
> Phiên bản: `local-test-terms-2026-12-21-v2`. Người vận hành: **Quang Hoàng – Nhà phát triển dự án cá nhân LINGOLENS.** Kênh liên hệ nội bộ: **Trao đổi trực tiếp với Quang Hoàng trong quá trình kiểm thử local.** Không công bố số điện thoại hoặc email cá nhân; địa chỉ email synthetic không phải địa chỉ hỗ trợ.
>
> Môi trường này chỉ dành cho người vận hành trưởng thành được Owner cho phép. Chỉ đăng ký Account thử và sử dụng dữ liệu synthetic, ảnh synthetic hoặc dữ liệu có quyền sử dụng phù hợp cho development/test nội bộ. Không dùng dữ liệu người dùng thật, dữ liệu cá nhân hoặc nội dung nhạy cảm trong các ca thử. Account thử D9 và các Account thử D10 có phạm vi dữ liệu, thao tác và mục tiêu xóa riêng; việc chấp nhận Điều khoản không cấp quyền xóa hay truy cập Account khác.
>
> Chức năng thử nghiệm có thể không ổn định. Flutter debug, Backend, PostgreSQL và Mailpit hoạt động trong cấu hình local đã kiểm tra. AI/TTS dùng fixture được duyệt; không bật Cloud AI/TTS, Push/Email production, billing hoặc provider trả phí. Kết quả fixture không chứng minh chất lượng hoặc readiness production.
>
> Khi bắt đầu đăng ký, Backend kiểm tra mật khẩu với dịch vụ HIBP Pwned Passwords miễn phí trên Internet. Backend gửi qua HTTPS chỉ năm ký tự đầu của mã băm SHA-1 của mật khẩu, không gửi mật khẩu dạng rõ, toàn bộ mã băm, email hoặc tên Account. Nếu kiểm tra không khả dụng hoặc mật khẩu không đạt chính sách, đăng ký dừng; quy tắc an toàn mật khẩu không được bỏ qua.
>
> Người vận hành tự đọc toàn bộ Điều khoản và Thông báo quyền riêng tư hiện hành trước khi xác nhận. Chấp nhận Điều khoản và xác nhận đã đọc Thông báo là hai hành động riêng. Xác nhận Thông báo không phải đồng ý cho xử lý ảnh Cloud hay mục đích tùy chọn. Nếu phiên bản thay đổi trước khi hoàn tất đăng ký, người vận hành phải xem và xác nhận lại bản mới.
>
> Không dùng Account thử để đăng nội dung công khai hoặc gửi email ra ngoài. Khi phát hiện sai Account, quyền truy cập ngoài phạm vi hoặc dữ liệu thật, dừng thử và trao đổi trực tiếp với Quang Hoàng. Xóa Vocabulary, Collection, Environment hoặc Account chỉ thực hiện theo phê duyệt mục tiêu và lifecycle riêng; giao diện local không hứa hẹn xóa backup/provider đã Deferred.

## Proposed local Privacy Notice — `local-test-privacy-2026-12-21-v2`

> **LINGOLENS — Thông báo xử lý dữ liệu cho thử nghiệm nội bộ local**
>
> Phiên bản: `local-test-privacy-2026-12-21-v2`. Người vận hành: **Quang Hoàng – Nhà phát triển dự án cá nhân LINGOLENS.** Kênh liên hệ nội bộ để hỏi, xem, sửa hoặc yêu cầu xóa dữ liệu thử: **Trao đổi trực tiếp với Quang Hoàng trong quá trình kiểm thử local.** Không công bố số điện thoại/email cá nhân; email synthetic không phải địa chỉ hỗ trợ.
>
> Mục đích xử lý: kiểm thử đăng ký và xác minh Account synthetic, phiên đăng nhập, Profile/tuổi, Calendar/Timezone, Environment, Library, Study/Progress và các luồng local được Owner duyệt riêng. Chỉ người vận hành trưởng thành được Owner cho phép sử dụng. Mỗi Account thử tách biệt; không dùng dữ liệu Account học tập hiện có để tạo hoặc xác minh Account D10.
>
> Dữ liệu dự kiến: email synthetic nhận OTP qua Mailpit local; tên hiển thị synthetic; mật khẩu do người vận hành nhập và giá trị bảo vệ Backend lưu; OTP, flow secret và phiên tạm thời; dữ liệu học synthetic; ảnh fixture synthetic và metadata kỹ thuật tối thiểu khi luồng ảnh được duyệt. Mật khẩu, OTP, flow secret và token không được lưu trong evidence hoặc log. Việc người vận hành tự chụp ảnh màn hình có thể làm lộ nội dung đang hiển thị; hãy che trường nhạy cảm trước khi chia sẻ.
>
> Nơi xử lý: Flutter debug trên thiết bị kiểm thử, NestJS/PostgreSQL/Mailpit trên máy local. Ảnh fixture chỉ gửi tới Backend local theo xác nhận riêng, không gửi tới Gemini hoặc Cloud TTS. Không gửi OTP qua email production, FCM/APNs hoặc dịch vụ Push. Quyền truy cập local dành cho người vận hành được Owner cho phép. Backup local nếu có phải kiểm kê riêng trước khi tuyên bố đã xóa hoàn toàn.
>
> Ngoại lệ kết nối Internet là HIBP Pwned Passwords khi bắt đầu đăng ký: Backend tính SHA-1 từ mật khẩu sau khi người vận hành nhập, gửi qua HTTPS chỉ năm ký tự đầu của mã băm và so khớp phần còn lại tại Backend. HIBP không nhận mật khẩu dạng rõ, toàn bộ mã băm, email hoặc tên Account từ request; dịch vụ có thể thấy IP đường ra và User-Agent kỹ thuật. Theo thông tin HIBP đã kiểm tra cho bản D9, web server log có thể được giữ tối đa 31 ngày. Pwned Passwords được HIBP công bố miễn phí, không cần API key hoặc billing cho lookup này. Nếu kiểm tra thất bại, Backend dừng đăng ký.
>
> Thời hạn lưu/xóa: dữ liệu Camera, active cleanup, receipt, backup và provider theo Retention Matrix C6.4 và các gate còn mở. HTTP Account deletion vẫn bị chặn. Owner phải duyệt riêng danh sách dữ liệu và mục tiêu xóa; Thông báo này không tuyên bố Account hoặc mọi bản sao đã bị xóa. Chính sách production, nghĩa vụ provider/backup và kiểm chứng thực tế vẫn cần phê duyệt/bằng chứng riêng.
>
> Khi nội dung hoặc version đổi, bản mới phải được trình bày đầy đủ và người vận hành xác nhận lại trước khi hoàn tất đăng ký. Xác nhận đã đọc Thông báo không cấp quyền Community, xử lý ảnh Cloud hoặc bất kỳ mục đích tùy chọn nào.

## Implementation gate after Owner approval

1. Verify exact approved version values in Backend local configuration without printing secrets; never change production configuration.
2. Present complete read-only Terms and Privacy separately in Flutter local debug runtime, with versions visible. Record operator actions in memory and send the exact two booleans/versions only after the human acts.
3. If I01 or I05 reports a policy mismatch, stop the flow and require a newly approved/current text; do not invent consent.
4. Keep password, OTP and flow secret transient, and retain registration/Android Manual Verification as Pending until exercised by Owner.

Primary HIBP technical source checked 2026-12-21: [HIBP API documentation](https://haveibeenpwned.com/API/v3). The local-only wording is an implementation proposal and does not assert legal sufficiency. Production legal/publication review remains open under B8.
