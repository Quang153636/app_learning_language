# D9 local test Terms and Privacy draft — Owner decision only

**Owner approval 2026-12-21, local development/test only:** The Owner approved the complete revised Terms/Privacy, HIBP disclosure, operator/contact, presentation procedure and exact version IDs below. No personal phone/email is published; the synthetic `.test` address is not a support address. This is not a production policy or M07 publication. See the [review evidence](PHASE_D9_LOCAL_POLICY_FINAL_REVIEW.md).

**Approved local presentation procedure:** keep a local, read-only copy of this complete document accessible to the adult operator before I01; show both version IDs beside the complete Terms and Privacy text. The operator personally reads both, then performs separate Terms acceptance and Privacy presentation acknowledgement through the controlled local registration sequence. Compare both IDs against the Backend's active local policy configuration before I01 and again at I05; if changed, stop and show the new approved texts. The [Owner-operated local runner](PHASE_D9_DISPOSABLE_ACCOUNT_PREPARATION.md) displays the complete policy and waits for these two actions; it does not assert consent for the operator. Flutter registration UI and M07 remain Blocked.

**Drafted 2026-12-20; approved for local development/test 2026-12-21. Not published for production.** Approved version IDs: `local-test-terms-2026-12-20-v1` and `local-test-privacy-2026-12-20-v1`. The exact values were activated in the ignored Backend local `.env`; Backend was started afterward, and nonsecret equality checks passed. `.env.example` remains an example. I01 and I05 must use the same current versions; `POLICY_CHANGED` requires renewed operator actions. No consent or registration action has been performed by the agent.

These drafts are operational wording for **one adult, synthetic, local development/test Account**. They do not establish legal compliance or production publication. [B1.1-R1b](PHASE_B1_DISCOVERY.md), [B6 I01/I05 and M07](PHASE_B6_API_CONTRACTS.md), [B8-D03/D04](PHASE_B8_SECURITY_PRIVACY_INFRASTRUCTURE.md), and [source notes](PHASE_D9_LOCAL_POLICY_SOURCE_NOTES.md) govern the gate. The [Vietnam Personal Data Protection Law 91/2025/QH15](https://vanban.chinhphu.vn/?classid=1&docid=214590&orggroupid=1&pageid=27160) and [Decree 356/2025/ND-CP](https://vanban.chinhphu.vn/?classid=0&docid=216387&pageid=27160) are effective from 2026-01-01; applicability and final wording need authorized legal/operating review before any real-user use.

## Proposed local test Terms of Service — `local-test-terms-2026-12-20-v1`

> **LINGOLENS — Điều khoản thử nghiệm nội bộ tại máy local**
>
> Phiên bản: `local-test-terms-2026-12-20-v1`. Người vận hành: **Quang Hoàng – Nhà phát triển dự án cá nhân LINGOLENS.** Kênh liên hệ nội bộ: **Trao đổi trực tiếp với Quang Hoàng trong quá trình kiểm thử local.**
>
> Môi trường này chỉ dành cho người vận hành trưởng thành đã được Owner cho phép kiểm thử nội bộ. Không cung cấp cho người dùng ứng dụng, không dùng dữ liệu cá nhân, ảnh thật hoặc nội dung không có quyền sử dụng. Chỉ dùng Account và dữ liệu synthetic được duyệt riêng cho D9.
>
> Chức năng đang thử nghiệm có thể không ổn định. Dữ liệu được xử lý trên Backend, PostgreSQL và Mailpit local theo cấu hình được kiểm tra trước khi thử; không bật Cloud AI/TTS, billing hoặc provider delivery. Việc dùng fixture không chứng minh chất lượng AI hay TTS production.
>
> Riêng khi bắt đầu đăng ký, Backend kiểm tra mật khẩu đã xuất hiện trong tập dữ liệu mật khẩu bị lộ qua dịch vụ Pwned Passwords của Have I Been Pwned (HIBP) trên Internet. Backend chỉ gửi năm ký tự đầu của mã băm SHA-1 của mật khẩu qua HTTPS; không gửi mật khẩu dạng rõ, toàn bộ mã băm, email hoặc tên Account cho HIBP. Nếu không kiểm tra được, yêu cầu đăng ký dừng; không bỏ qua quy tắc an toàn mật khẩu.
>
> Người vận hành phải tự đọc toàn bộ Điều khoản và Thông báo quyền riêng tư hiện hành trước khi xác nhận. Việc chọn chấp nhận Điều khoản là hành động riêng; việc xác nhận đã xem Thông báo quyền riêng tư không thay thế sự đồng ý cho mục đích tùy chọn hoặc xử lý ảnh Cloud. Nếu phiên bản thay đổi giữa đăng ký và hoàn tất, người vận hành phải đọc và xác nhận lại bản mới.
>
> Không dùng Account thử để đăng nội dung công khai, gửi email ra ngoài hoặc lưu dữ liệu thật. Dừng thử nghiệm và liên hệ **Quang Hoàng qua trao đổi trực tiếp trong quá trình kiểm thử local** khi phát hiện dữ liệu hoặc quyền truy cập ngoài phạm vi. Việc xóa mục từ, Collection và Environment chỉ được thực hiện với mục tiêu đã được Owner duyệt; xóa Account và backup/provider erasure không được hứa hẹn qua giao diện local này.

**Action to record:** explicit Terms acceptance, version and action time; rejection ends registration. The Privacy presentation acknowledgement is separate. No optional consent is inferred.

## Proposed local test Privacy Notice — `local-test-privacy-2026-12-20-v1`

> **LINGOLENS — Thông báo xử lý dữ liệu cho thử nghiệm nội bộ local**
>
> Phiên bản: `local-test-privacy-2026-12-20-v1`. Người vận hành: **Quang Hoàng – Nhà phát triển dự án cá nhân LINGOLENS.** Kênh yêu cầu xem/sửa/xóa và liên hệ nội bộ: **Trao đổi trực tiếp với Quang Hoàng trong quá trình kiểm thử local.**
>
> Mục đích xử lý: đăng ký và xác minh Account thử, duy trì phiên đăng nhập, tạo dữ liệu học synthetic, kiểm thử Library/Study/Progress và kiểm chứng các thao tác xóa V08/L07/E05 đã được duyệt. Chỉ người vận hành được Owner chỉ định dùng môi trường này.
>
> Dữ liệu dự kiến: địa chỉ email synthetic nhận qua Mailpit local; tên hiển thị synthetic; mật khẩu do người vận hành nhập và giá trị bảo vệ mà Backend lưu; OTP/proof và phiên tạm thời; Environment, Vocabulary, Collection, Study/Progress synthetic; ảnh fixture synthetic và metadata kỹ thuật tối thiểu cho kiểm thử. Không nhập ảnh người thật, dữ liệu nhạy cảm hoặc credential vào evidence/log.
>
> Nơi xử lý: Flutter debug trên thiết bị kiểm thử, NestJS/PostgreSQL/Mailpit trên máy local. Ảnh fixture chỉ gửi tới Backend local theo xác nhận riêng; không gửi tới Gemini, Cloud TTS, FCM/APNs hoặc email bên ngoài trong phạm vi kiểm thử này. Quyền truy cập local chỉ dành cho người vận hành được Owner cho phép. Các bản sao lưu local nếu có phải được kiểm kê riêng trước khi tuyên bố đã xóa hoàn toàn.
>
> Kiểm tra mật khẩu khi bắt đầu đăng ký là ngoại lệ kết nối Internet: Backend tính SHA-1 từ toàn bộ mật khẩu sau khi người vận hành nhập xong, gửi qua HTTPS năm ký tự đầu của mã băm tới HIBP Pwned Passwords, rồi so khớp phần mã băm còn lại tại Backend. HIBP không nhận mật khẩu dạng rõ, toàn bộ mã băm, email hoặc tên Account từ request này; HIBP có thể thấy IP đường ra của Backend và User-Agent kỹ thuật. Theo chính sách HIBP, web server log có thể được giữ tối đa 31 ngày. Nếu HIBP không phản hồi hợp lệ trong thời hạn kiểm tra, đăng ký trả lỗi phụ thuộc không khả dụng thay vì bỏ qua kiểm tra. Dịch vụ Pwned Passwords hiện được HIBP công bố miễn phí, không cần API key hoặc billing cho lookup này.
>
> Thời hạn và xóa: vòng đời Camera và các mục xóa active tuân theo Retention Matrix C6.4 trong phạm vi đã triển khai. Receipt và backup có mốc riêng; bằng chứng xóa backup/provider production vẫn mở. HTTP Account deletion hiện bị chặn. Khi kết thúc thử nghiệm, Owner sẽ duyệt riêng danh sách mục tiêu và quy trình cleanup; Thông báo này không tuyên bố Account hoặc mọi bản sao đã bị xóa.
>
> Nếu cần hỏi về dữ liệu thử nghiệm hoặc dừng sử dụng Account, liên hệ **Quang Hoàng qua trao đổi trực tiếp trong quá trình kiểm thử local**. Khi nội dung Thông báo đổi, bản mới phải được trình bày và ghi nhận lại đúng phiên bản trước khi hoàn tất đăng ký. Xác nhận đã xem Thông báo không phải sự đồng ý cho mục đích tùy chọn hoặc xử lý ảnh Cloud.

**Action to record:** Privacy presentation acknowledgement, version and action time. The Owner must verify the actual local topology, accessible display path, contact identity and final wording before any operator action. Production policy/legal review remains B8-D03.
