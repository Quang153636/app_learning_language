# LINGOLENS Agent Kit v0.4 — Hướng dẫn tích hợp

## 1. Nâng cấp từ v0.3
Giải nén ZIP vào thư mục tạm. So sánh với các tài liệu đã chỉnh trong project trước khi hợp nhất. Đặt `AGENTS.md` tại root `app_learning_language`, giữ `FE/AGENTS.md` cho quy tắc FE, và đặt `docs/ARCHITECTURE.md`, `docs/PROJECT_MAP.md`, `design-system/lingolens/MASTER.md` trong `FE/`. `INSTALL.md` và `PROMPTS.md` là hướng dẫn sử dụng, không bắt buộc Codex đọc mỗi lần. Nguồn Skills dùng chung nằm tại workspace-root `.agents/skills/` (từ `FE/`: `../.agents/skills/`); giữ workspace-root `skills-lock.json`, source Dart và các page override/reference đã có. Không ghi đè PROJECT_MAP đã được xác minh bằng bản mẫu UNVERIFIED trong ZIP; chỉ hợp nhất quy tắc mới ở cuối file. Giữ các quyết định thiết kế đã duyệt trong master hiện có. Không tạo thêm design-system.md trùng MASTER.md.

Kiểm tra trong PowerShell tại `FE/`:
```powershell
Test-Path AGENTS.md
Test-Path docs/ARCHITECTURE.md
Test-Path docs/PROJECT_MAP.md
Test-Path design-system/lingolens/MASTER.md
Test-Path ../AGENTS.md
Test-Path ../skills-lock.json
Test-Path ../.agents/skills/ui-ux-pro-max/SKILL.md
Test-Path ../.agents/skills/tdd/SKILL.md
```
Các đường dẫn cần dùng phải tồn tại; skill khác kiểm tra theo nhiệm vụ. Mở phiên Codex mới để nhận hướng dẫn cập nhật. Không cần cài lại skills.

## 2. Bootstrap context (chỉ lần đầu hoặc khi map chưa xác minh)
Dùng prompt bootstrap trong PROMPTS.md. Nếu đã có map chính xác, chỉ bổ sung đường dẫn UI/shared components và references cần thiết; không quét toàn bộ lại. Kiểm tra token với Figma Inspect trước khi duyệt baseline. Không sửa source Dart ở bước bootstrap.

## 3. Phát triển chức năng theo ảnh
Gửi prompt nêu chức năng/acceptance criteria và đính kèm ảnh trực tiếp trong phiên Codex hỗ trợ ảnh, hoặc cung cấp đường dẫn ảnh thực tế mà agent đọc được. Một ảnh cho mỗi màn hình/trạng thái nếu có. Nếu không nhìn thấy ảnh trong phiên, cung cấp lại ảnh hoặc file có thể truy cập; agent phải báo thiếu thay vì giả vờ đã đọc. Có thể dùng prompt ngắn trong PROMPTS.md. Không cần lưu mọi ảnh vào repository. Nếu cần dùng lại qua phiên, lưu reference đã được phép và không chứa dữ liệu nhạy cảm.

## 4. Kiểm tra kết quả
Yêu cầu Codex nêu ảnh/screen đã phân tích, skill thực sự áp dụng, scope, test, chênh lệch ảnh và những gì chưa xác minh. Xem git diff, chạy/đối chiếu app tại viewport tương đương. Không coi tài liệu Markdown là cơ chế cưỡng chế; dùng CI/analyzer/tests/review cho các ràng buộc có thể kiểm tra.

Nguồn tham khảo công khai: https://github.com/mattpocock/skills ; https://github.com/nextlevelbuilder/ui-ux-pro-max-skill ; https://developers.openai.com/cookbook/examples/codex/iterating-development-workflows-with-codex . Bản cài local, source code và thông số Figma gốc chưa được kiểm tra; kit không thực thi Flutter hay skill generator.
