# LINGOLENS — Prompt sử dụng với Codex

## Khởi tạo context (một lần nếu chưa có map đã xác minh)

> Đọc AGENTS.md, docs/ARCHITECTURE.md, docs/PROJECT_MAP.md và design-system/lingolens/MASTER.md. Kiểm tra cấu trúc source hiện tại, phiên bản dependency cần thiết, shared UI, feature/page/route, public contracts, provider và test paths. Đối chiếu skill local theo nội dung SKILL.md và prerequisites. Cập nhật PROJECT_MAP dựa trên thông tin đã xác minh; ghi rõ thiếu hoặc chưa biết. Báo cáo khác biệt kiến trúc/design system. Không sửa source Dart hoặc skill, không tự duyệt các token đề xuất.

## Prompt dùng hằng ngày — đính kèm ảnh khi gửi

> Triển khai [tên chức năng/màn hình] cho LINGOLENS dựa trên ảnh thiết kế đính kèm. Trước khi code, đọc AGENTS.md và design-system/lingolens/MASTER.md, cùng tài liệu/override liên quan. Tuân thủ kiến trúc dự án, sử dụng các skill local phù hợp từ Matt Pocock và UI UX Pro Max. Chỉ đọc feature và dependency cần thiết. Đối chiếu giao diện với ảnh, dùng dữ liệu thật theo contract hiện có, kiểm thử và báo cáo sai khác hoặc phần chưa xác minh.
>
> Yêu cầu nghiệp vụ / acceptance criteria: [nêu rõ hành vi, điều kiện thành công/lỗi và phạm vi].

## Ví dụ Flashcard — đính kèm ảnh Figma

> Triển khai màn hình Flashcard dựa trên ảnh đính kèm. Tuân thủ AGENTS.md, đọc MASTER.md trước khi code và áp dụng skill phù hợp. Hiển thị từ vựng/phiên âm, phát âm, lật thẻ, thẻ trước/sau, đánh giá đã nhớ/chưa nhớ; lưu tiến độ độc lập theo ngôn ngữ. Dùng contract có thật; báo nếu quy tắc lập lịch hoặc API chưa có. Không đọc toàn bộ project, chỉ kiểm tra feature và dependencies liên quan. Test và đối chiếu ảnh thiết kế, báo mọi khác biệt.

## Sửa logic không liên quan UI (không cần ảnh)

> Sửa lỗi khi chuyển ngôn ngữ mà XP vẫn hiển thị theo ngôn ngữ trước. Tuân thủ AGENTS.md và kiến trúc, dùng diagnosing-bugs và tdd theo skill local. Xác định nguyên nhân, kiểm tra dependency bị ảnh hưởng, bổ sung regression test. Không thay đổi UI nếu không cần. Báo kết quả test thực tế.

## Khi ảnh mâu thuẫn master

> Giữ nguyên quy chuẩn toàn cục. Chỉ áp dụng ngoại lệ [mô tả cụ thể] cho [màn hình] nếu tôi đã phê duyệt. Ghi ngoại lệ lâu dài vào page override tương ứng; không thay đổi theme toàn app. Nếu còn xung đột chưa được duyệt, báo trước khi sửa phần bị ảnh hưởng.
