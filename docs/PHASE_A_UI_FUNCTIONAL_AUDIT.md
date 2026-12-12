# LINGOLENS — Phase A Quality Gate 2: UI & Functional Audit

**Ngày:** 2026-12-12 · **Phạm vi:** Stage 1–11.1, UI-first; Android phone và widget seams hiện có. **Kết luận: Fail trong phạm vi Quality Gate 2.** Không remediation hoặc chuyển Phase B.

## 1. Executive Summary

Đã kiểm kê và mở **21/21 ảnh Figma** trong `design-system/lingolens/references/`, đối chiếu với màn tương ứng, `MASTER.md` và source hiện tại. Không có page override tại `design-system/lingolens/pages/`. Bố cục chính, thứ tự nội dung và các CTA của các màn Light nhìn chung theo ảnh; các khác biệt do viewport Android, co giãn chữ, fixture preview và tài sản ảnh tạm được phân biệt bên dưới. Không có Figma Inspect nên không kết luận pixel-perfect.

**Verified Defect:** Dark Mode làm chữ trên nền pastel gần như không đọc được ở Create Post, Create Group và một số phần tử Groups; đã tái hiện trên Android 17 emulator với source hiện tại. Đây là lỗi High vì mất thông tin ngôn ngữ/nhóm và trạng thái tham gia trên các màn thuộc phạm vi Phase A. Bốn bottom navigation còn lệch hình dạng camera action và cách biểu đạt tab được chọn; đây là finding Medium liên quan trực tiếp QG1 M3. **Số finding mới:** Critical 0 · High 1 · Medium 1 · Low 0. H1–H2 của Quality Gate 1 còn nguyên, không tính lại vào số này.

`flutter analyze` sạch; **206/206** preview feature/responsive widget tests pass, nhưng vẫn có cảnh báo tap miss của QG1 H2. Debug opt-in thực tế khởi động Choose Language; APK profile build với cùng preview define thực tế khởi động Welcome. Không có kết luận cho release artifact, iOS hoặc screen reader thực tế.

**Quy ước bằng chứng:** `VD` = verified defect bằng runtime/source; `PR` = potential risk chưa chứng minh lỗi runtime; `DF` = deferred feature theo roadmap/spec; `NV` = chưa kiểm chứng. Bằng chứng widget test chỉ xác nhận điều test assert, không tương đương Android/iOS runtime hay TalkBack/VoiceOver. Audit không tạo RED/GREEN hồi tố.

**Skills đã đọc/áp dụng:** `.agents/skills/ui-ux-pro-max/SKILL.md` (checklist app về visual, contrast, responsive, semantics); `.agents/skills/design-system/SKILL.md` và `references/token-architecture.md` (đối chiếu primitive/semantic/component tokens); `.agents/skills/tdd/SKILL.md`, `tests.md`, `mocking.md` (đánh giá public test seam và giới hạn bằng chứng). Không dùng generator/CLI của skill, không thêm test.

## 2. Figma Reference & Screen Coverage Matrix

Ảnh Figma đều là Light/default ở kích thước raster, không phải Figma Inspect. Cột ảnh runtime dùng artifact đã có nếu còn liên quan tới page; các file `build/screenshots/` là bằng chứng lịch sử trong workspace, còn `artifacts/phase_a_qg2_*` là ảnh Android mới của audit này. Page override: **không có**.

| Figma | Màn/implementation | Ảnh render đối chiếu | Nhận xét thị giác và trạng thái |
|---|---|---|---|
| `Figma01_Welcome.png` | `onboarding/.../welcome_page.dart` | `artifacts/phase_a_qg2_profile_startup_define_on.png` | Cùng thứ tự logo, minh họa, copy, chip và CTA; hình minh họa hiện là tài sản thay thế, không giống nguyên bản hoàn toàn. |
| `Figma02_Register.png` | `auth/.../register_page.dart` | `artifacts/phase_a_qg2_register_profile.png` | Profile runtime Light: trật tự trường, consent, CTA và Google theo hierarchy Figma; không hardcode dữ liệu mẫu. Badge chính sách mật khẩu được bỏ vì quy tắc chưa duyệt. |
| `Figma03_Login.png` | `auth/.../login_page.dart` | `artifacts/phase_a_qg2_login_profile.png` | Profile runtime Light: trường, remember/recovery, provider và CTA theo hierarchy Figma; Google “G”/Apple icon tạm khác tài sản Figma. |
| `Figma05_Choose_Language.png` | `learning_environment/.../choose_language_page.dart` | `artifacts/phase_a_qg2_choose_debug.png` | Bốn thẻ ngôn ngữ, chọn EN, goal 5/10/20 và CTA tương ứng; khoảng trắng thay đổi theo viewport, không cắt CTA. |
| `Figma06_Home_EN.png` | `home/.../home_page.dart` | `artifacts/phase_a_qg2_home_en_debug.png` | Header, metric, hero, goal, review, community và nav đúng thứ tự; camera nav hình vuông bo góc khác các tab khác. |
| `Figma08_Home_ZH.png` | shared `home_page.dart` | `build/screenshots/home_zh.png` | Hệ màu ZH teal trên hero/chip, CTA review tím; ảnh lịch sử và widget isolation, không phải capture mới ở QG2. |
| `Figma07_Switch_Environment.png` | `learning_environment/.../switch_environment_page.dart` | `build/screenshots/stage42_switch_en.png` | Notice mint, thẻ active/other và CTA dưới theo Figma; fixture EN/ZH và JA/KO chưa bắt đầu. |
| `Figma10_AI_Camera.png` | `camera/.../ai_camera_page.dart` | `build/screenshots/stage51_camera_en.png` | Ba box trùng ba vật trong ảnh thay thế; Figma ghi 4 item nhưng chỉ vẽ 3 box, source chọn 3 để nhất quán theo `PRODUCT_SPEC.md:166-169`. |
| `Figma11_Vocabulary_Result.png` | `vocabulary/.../vocabulary_result_page.dart` | `build/screenshots/stage61_vocabulary_en.png` | Thẻ từ, nghĩa, ví dụ, hai action và footer theo Figma; ảnh vật tạm và số liệu fixture. |
| `Figma16_Flashcard.png` | `flashcard/.../flashcard_page.dart` | `build/screenshots/flashcard_front_pixel7_android17.png` | Thẻ giữa, progress, điều hướng, đánh giá theo Figma; 1/3 khác 4/10 của mock vì preview chỉ có ba card, không phải thiếu chức năng production. |
| `Figma19_Community_Feed.png` | `community/.../community_page.dart` | `build/screenshots/stage81_feed_en_final.png`; `artifacts/phase_a_qg2_community_dark_debug.png` | Feed, filter, post, nav theo thứ tự; ảnh post dùng desk photo tạm, avatar dùng initials. |
| `Figma20_Create_Post.png` | `community/.../create_post_page.dart` | `build/screenshots/stage82_create_en.png`; `artifacts/phase_a_qg2_create_post_dark_debug.png` | Thành phần Light đầy đủ; banner ngôn ngữ ở Dark **VD H-UI1**. Trường Figma dùng nhãn phía trên, render dùng nhãn nổi trên viền, sai khác nhỏ nhưng nhãn còn nhìn thấy. |
| `Figma21_Post_Detail.png` | `community/.../post_detail_page.dart` | `build/screenshots/stage83_detail_en_top.png` | Bài viết, ảnh, reaction, bình luận và composer theo Figma; ảnh thay thế. Dark/landscape runtime: **NV**. |
| `Figma22_Study_Groups.png` | `community/.../widgets/study_groups_section.dart` | `build/screenshots/stage84_groups_en_final.png`; `artifacts/phase_a_qg2_groups_dark_debug.png` | Search, group/friend/suggestion đúng thứ tự; Dark mất chữ `Đã vào` và avatar trên nền pastel **VD H-UI1**. |
| `Figma22b_Create_Group.png` | `community/.../create_study_group_page.dart` | `build/screenshots/stage85_create_en_final.png`; `artifacts/phase_a_qg2_create_group_dark_debug.png` | Form, topic, QR minh họa, CTA đầy đủ; banner Dark **VD H-UI1**. |
| `Figma22c_Join_Group_QR.png` | `community/.../join_study_group_page.dart` | `build/screenshots/stage86_join_en.png` | QR minh họa, nhập mã, kết quả tìm và CTA theo Figma; camera/gallery/join là pending, không phải luồng thật. Dark runtime: **NV**. |
| `Figma22d_Study_Friend_Chat.png` | `community/.../study_friend_chat_page.dart` | `build/screenshots/stage87_chat_en_final.png` | Header, bong bóng, card từ, composer theo Figma; gửi/đính kèm pending. Dark runtime: **NV**. |
| `Figma14_Vocabulary_Library.png` | `vocabulary/.../vocabulary_library_page.dart` | `build/screenshots/stage91_library_en_final.png`; `artifacts/stage10_2/library_dark_final.png` | Shortcut, search, filter, collection, recent words và nav đầy đủ; asset ảnh tạm, nav camera pill khác Home. |
| `Figma26_Profile.png` | `profile/.../profile_page.dart` | `artifacts/phase_a_qg2_profile_en_debug.png`; `artifacts/phase_a_qg2_profile_dark_debug.png` | Profile, hai môi trường, menu và nav theo Figma; avatar mặc định thay ảnh người, menu thao tác tích hợp còn pending. |
| `Figma27_Theme_Settings.png` | `profile/.../theme_settings_page.dart` | `artifacts/phase_a_qg2_theme_light_debug.png`; `artifacts/stage10_2/theme_dark_final.png` | Hai preview card, ba lựa chọn và nút Apply theo Figma; Dark áp dụng qua UI trong QG2. |
| `Figma06b_Notifications.png` | `notifications/.../notifications_page.dart` | `artifacts/stage11_1/notifications_en_light.png`, `notifications_en_dark.png`, `notifications_zh_dark.png` | Header, filter, unread cards, friend actions và nhóm ngày theo Figma; content ZH tách biệt. Không capture mới QG2. |

**UI completeness Phase A:** 21 reference có page/composition tương ứng. Các control gắn `pending` được ghi rõ trong roadmap/test; QR chỉ minh họa, media/audio, social posting/joining, login/session, camera/AI, save/collection và persistence là **DF**. Figma là ảnh một state; loading/error/empty production cho backend còn **DF**, không tự biến thành defect Phase A. Asset tạm và icon thay thế là sai khác đã công bố, không được xem là final fidelity.

## 3. Screen & Navigation Audit Matrix

| Luồng/state | Bằng chứng | Kết quả/giới hạn |
|---|---|---|
| Welcome ↔ Register/Login, form validation, Back | QG1 default `37/37`; `test/app_test.dart`; QG2 profile Welcome→Register→Login screenshots | Navigation giữa các màn và default form Android verified; validation/Back dựa vào widget test và roadmap. Auth thành công và session là **DF**. |
| Debug Choose → Home EN/ZH, Daily Goal | `home_page_test.dart:30-84`; QG2 Choose→Home EN screenshot, 7/10 | EN runtime verified; goal 5/10/20 và ZH isolation qua widget tests. Persistence **DF**. |
| Home ↔ Switch EN/ZH, Back/Close | `switch_environment_page_test.dart:26-128`; Stage 4.2 screenshots | Widget verified: mỗi goal preview được giữ khi đổi rồi quay lại. Production environment identity **DF**. |
| Home/Community/Library/Profile bottom navigation | QG2 Home→Profile→Community; QG1 M3; source bốn implementations | Các route đã thử hoạt động ở EN; hình dạng camera và semantic selected không đồng nhất **M-UI1**. Không thử mọi tổ hợp tab runtime. |
| Home/Community/Library → Camera → Vocabulary → Flashcard, Back | `camera_navigation_test.dart`, `vocabulary_result_navigation_test.dart`, `flashcard_navigation_test.dart`; Stage 5–7 screenshots | Widget verified theo fixture EN/ZH. H2 làm một assertion Vocabulary Result không đáng tin; không nâng thành lỗi CTA runtime. |
| Feed ↔ Post Detail/Create Post, filter/reaction | `community_page_test.dart`, `post_detail_page_test.dart`, `create_post_page_test.dart` | Widget verified; QG2 đã mở Create Post Dark từ Feed. Publish/picker/comment send là **DF/pending**. |
| Groups ↔ Create/Join/Chat; search/empty/invalid | `study_groups_tab_test.dart`, `create_study_group_page_test.dart`, `join_study_group_page_test.dart`, `study_friend_chat_page_test.dart` | Widget verified; QG2 đã mở Groups→Create Group Dark. QR scanning, invite issuance, message send là **DF**. |
| Library search/filter/Flashcard | `vocabulary_library_page_test.dart` | Widget verified EN/ZH, empty/keyboard state; production collections/quiz/audio **DF**. |
| Profile → Theme, draft cancel/apply, System | `theme_settings_page_test.dart:11-146`; QG2 Light→Dark runtime | Dark Apply và Profile/Community navigation Android verified; System-following chỉ widget verified. Theme persistence **DF**. |
| Bells → Notifications, unread/filter/Back | `notifications_page_test.dart:22-265`; Stage 11.1 screenshots | Widget verified EN/ZH, read state và Back; delivery/friend accept **DF**. Runtime QG2 không lặp lại. |

## 4. Responsive & Accessibility Audit

`test/responsive_design_audit_test.dart:15-92` kiểm **12 variant Stage 2–6** tại 320×640, 360×640, 360×800, 390×844, 412×915, 430×932, 480×960 và 640×360 landscape ở 100%. `:93-184` kiểm 125/150/200% tại các viewport đại diện; `:185+` kiểm auth với keyboard inset. Stage 7–11.1 dùng widget tests riêng cho 320/390/480 và 200%/keyboard theo từng màn. Suite QG2 pass, không báo RenderFlex exception trong các assertion đã chạy. Ảnh cũ `build/screenshots/responsive_*` và `flashcard_200_pixel7_android17.png` cho thấy CTA còn truy cập trong các state được chụp. Đây không phải xác nhận tất cả **21 màn × mọi viewport × Dark/Light × landscape × keyboard**.

Các page chính dùng `SafeArea` và scroll, footer CTA đặt tách nội dung; form Create/Join/Chat có test keyboard. Bottom nav Home chuyển camera xuống hàng riêng ở chữ lớn, Community dùng `Wrap`, Library/Profile cố định `Row` với height tăng theo text scale. Rủi ro chưa xác minh (**PR**): các nhánh layout này có thể khác thứ tự focus/semantics hoặc che content ở một số tổ hợp landscape/200% chưa test, nhất là bốn nav của M3. Touch target mặc định cần đo trên widget thực và screen reader; audit này không đo hitbox toàn bộ control. Không tuyên bố đạt WCAG/đạt 48dp cho mọi control chỉ vì widget test pass. `HomeNavItem` có `Semantics(selected: ...)`, Community nav cũng gắn `selected`; Library/Profile `_Nav` không khai báo selected semantics rõ ràng (`vocabulary_library_page.dart:507+`, `profile_page.dart:438+`): **PR** cho thông báo tab hiện tại trên screen reader, liên hệ M-UI1; chưa kiểm TalkBack/VoiceOver.

## 5. Light/Dark/System Theme Audit

| Chế độ | Bằng chứng | Kết quả |
|---|---|---|
| Light | Figma 21 màn; QG2 Choose/Home/Profile/Theme; Stage screenshot các page khác | Composition chính theo tham chiếu; đo định lượng từng contrast/touch target **NV**. |
| Dark | QG2 Profile, Community, Create Post, Groups, Create Group; Stage 10.2 Home/Library/Theme; Stage 11.1 Notifications EN/ZH | Các màn QG2 render và state EN giữ nguyên; **H-UI1** làm mất chữ trên pastel ở ba màn Community. Dark của auth, Camera, Vocabulary Result, Flashcard, Post Detail, Join Group, Chat, Switch/Choose: runtime **NV**. |
| System | `theme_settings_page_test.dart:123+`, `app.dart:19-24` | Widget verified phản ứng brightness; chuyển system appearance trên thiết bị thật **NV**. |

Dark dùng `ColorScheme.fromSeed` từ brand violet (`app_theme.dart:7-65`). Screenshot QG2 cho thấy chính nền pastel Light cố định kết hợp text kế thừa Dark gây lỗi; việc seed theme đúng ở app-level không đủ bảo đảm contrast trong feature widgets. Learning Palette EN tím và ZH teal xuất hiện đúng ở Home/Notifications screenshot; JA/KO Home palette còn chưa được duyệt (**DF**). Chưa đo contrast số học cho toàn bộ icon, border và trạng thái pressed/disabled.

## 6. Design System Compliance

MASTER v0.4.0 chi phối brand, hierarchy, spacing/radius, typography, Learning Palette và contrast `>=4.5:1` cho text thường; các ảnh raster không cho Figma Inspect. `AppTheme` và `AppColors` tập trung token; kiểm code thấy phần lớn compositional widgets dùng `AppSpacing`, `AppRadius`, `AppTypography`, Material icon family. Các thay đổi chiều cao/Wrap để giữ chữ 200% là điều chỉnh responsive hợp lý dù không trùng pixel Figma. Hình minh họa Welcome, desk photo, avatar/Google/Apple tạm và glyph QR minh họa là **deviation/DF asset**, đã được ghi trong roadmap; chưa thay thế bằng tài sản được duyệt. **H-UI1** vi phạm trực tiếp quy tắc contrast của MASTER §3.2. **M-UI1** vi phạm kỳ vọng một `AppBottomNavigation` nhất quán của MASTER §6. Không thấy nguồn page override để hợp thức hóa ngoại lệ này.

UI copy tĩnh đi qua `AppLocalizations`/ARB tiếng Việt; `app.dart:16-18` cố định UI locale `vi`. EN/ZH là *ngôn ngữ học*, không phải UI locale. Các chuỗi vocabulary, tên người/nhóm và số preview đi từ fixture theo ngôn ngữ, không được coi là nội dung production. Chưa kiểm định đầy đủ phát âm/chữ CJK trên iOS hoặc font fallback và định dạng số qua mọi locale (**NV/DF**).

## 7. Preview Safety Verification

`app_router.dart:28-35` đặt `previewEnabled = kDebugMode && bool.fromEnvironment('LINGOLENS_ENABLE_UI_PREVIEW')`; mọi `/__preview/...` chỉ được đăng ký trong nhánh này. Debug **opt-in** QG2 chạy `flutter run -d emulator-5554 --dart-define=LINGOLENS_ENABLE_UI_PREVIEW=true --no-pub`, thực tế mở Choose Language (`artifacts/phase_a_qg2_choose_debug.png`). Debug **opt-out** dựa vào QG1 `flutter test` default 37/37 và các route opt-out tests; QG2 không launch opt-out riêng. APK **profile** hiện tại build với cùng define, cài/lauch emulator và thực tế mở Welcome (`artifacts/phase_a_qg2_profile_startup_define_on.png`), phù hợp guard. Không tạo auth/session/token hoặc fake success trong các route production đã rà.

Giới hạn: chưa gửi deep link trực tiếp đến `/__preview` trong profile, chưa build/run release, chưa đo code/fixture tree shaking trong AOT artifact. Việc import fixture còn ở source là **PR** đã nêu QG1, không phải bằng chứng leak production. Profile startup là bằng chứng route entry, không chứng minh mọi đường truy cập route hay loại bỏ fixture khỏi binary.

## 8. Findings (mới trong Quality Gate 2)

### Critical

Không có finding Critical được xác minh.

### High

**H-UI1 — Dark Mode làm mất tương phản chữ/trạng thái trên nền pastel (VD).**

- **Evidence:** `artifacts/phase_a_qg2_create_post_dark_debug.png`: banner “Đăng vào: Cộng đồng Tiếng Anh · EN” gần như không đọc được; `create_post_page.dart:105-117` dùng `AppColors.primarySoft` và `AppTypography.label` không đặt foreground. `artifacts/phase_a_qg2_create_group_dark_debug.png`: banner “Ngôn ngữ nhóm: Tiếng Anh · EN” tương tự; `create_study_group_page.dart:99-121`. `artifacts/phase_a_qg2_groups_dark_debug.png`: `Đã vào` và initials avatar trên pastel gần như mất chữ; `study_groups_section.dart:132-158`. Cả ba ảnh là debug runtime Android 17 sau khi áp dụng Dark qua Theme Settings. Mẫu hiện tại không đáp ứng khả năng đọc theo MASTER §3.2; chưa đo tỷ lệ contrast số học.
- **Impact:** Người dùng Dark Mode khó nhận biết ngôn ngữ đích, nhóm đã tham gia và mã avatar. Thông tin trạng thái bị truyền đạt yếu dù các thao tác còn hiện.
- **Đề xuất cho remediation sau QG2:** Ghép surface pastel với foreground semantic có contrast trong cả hai theme; kiểm Dark/Light cho mọi call site dùng nền `AppColors.*Soft/*Background`, đặc biệt EN/ZH banner/chip. Thêm widget assertions hoặc kiểm định contrast thực và screenshot review của các màn bị ảnh hưởng. Không sửa trong audit này.

### Medium

**M-UI1 — Bottom navigation trôi về hình dạng và semantic selected (VD thị giác; PR screen reader), liên hệ QG1 M3.**

- **Evidence:** `artifacts/phase_a_qg2_home_en_debug.png` camera action vuông bo góc; `artifacts/phase_a_qg2_community_dark_debug.png` hình tròn; `artifacts/phase_a_qg2_profile_en_debug.png` và `artifacts/stage10_2/library_dark_final.png` dùng pill. Source: `home_widgets.dart:742-855`, `community_page.dart:450-540`, `vocabulary_library_page.dart:395-450,507+`, `profile_page.dart:314-365,438+`. Home/Community khai báo `Semantics(selected: ...)`; Library/Profile `_Nav` chỉ đổi màu, chưa thấy selected semantics rõ. QG1 M3 đã xác nhận bốn implementation; QG2 bổ sung tác động UI thực tế. Screen reader chưa chạy nên rủi ro thông báo tab selected là **PR**, không ghi là lỗi runtime đã chứng minh.
- **Impact:** Nav thay hình camera và tín hiệu chọn tab khi di chuyển giữa bốn màn; nguy cơ người dùng screen reader không được báo tab hiện tại ở Library/Profile.
- **Đề xuất:** Remediation chung với QG1 M3: thống nhất component contract/icon/selected semantics/touch target, rồi kiểm widget semantics và Android/iOS screen reader tại bốn call site. Không tính M3 lần nữa thành finding riêng.

### Low

Không có finding Low mới. Các asset tạm là sai khác đã công bố/deferred, không tính như defect mới.

## 9. Runtime, Test & Screenshot Evidence

| Kiểm chứng QG2 | Kết quả thực tế |
|---|---|
| `flutter analyze` ngoài sandbox | Exit 0, `No issues found!` (11.9s). Sandbox ban đầu không đọc được Flutter SDK Git metadata; chạy ngoài sandbox theo approval. |
| `flutter test test/features test/responsive_design_audit_test.dart --dart-define=LINGOLENS_ENABLE_UI_PREVIEW=true --reporter compact` | Exit 0, **206 pass** trong ~3m20s. Có warning tap miss tại `vocabulary_result_page_test.dart:100`, trùng QG1 H2; không tính là GREEN bảo đảm CTA cuối. Không chạy lại combined preview suite vì QG1 H1 đã chứng minh 22 test startup fail do cấu hình. |
| Android 17/API 37 emulator, debug opt-in | Build/install/run thành công. QG2 ảnh Choose→Home EN→Profile→Theme Apply Dark→Community→Create Post→Groups→Create Group. 1080×2400 physical; text scale thiết bị mặc định. Ảnh `artifacts/phase_a_qg2_*_debug.png`. Không có kiểm máy thật. |
| Android 17/API 37 emulator, profile auth navigation | Sau profile startup tại Welcome, chạm `Bắt đầu học` mở Register, `Đăng nhập ngay` mở Login; ảnh `artifacts/phase_a_qg2_register_profile.png`, `phase_a_qg2_login_profile.png`. Chưa submit form hay thử hệ thống Back trên profile. |
| `flutter build apk --profile --dart-define=LINGOLENS_ENABLE_UI_PREVIEW=true --no-pub` | Exit 0, `app-profile.apk` 84.3MB; cài qua `adb install -r` success; `am start` mở Welcome, ảnh `artifacts/phase_a_qg2_profile_startup_define_on.png`. Không phải release verification. |
| Evidence tái dùng | `artifacts/stage10_2/*.png` và `artifacts/stage11_1/*.png` là tracked screenshots; `build/screenshots/stage*` là ảnh lịch sử local. QG1 default suite 37/37 và preview combined 214 pass/22 fail được đối chiếu, không chạy lặp. |

`flutter run` log có dòng emulator `Skipped ... frames` trong lúc launch và chuyển màn; audit chưa có profiling/benchmark nên **không** quy thành defect hiệu năng. Các screenshot chỉ kiểm tra visual state tại thời điểm chụp, không chứng minh touch/focus/scroll ở mọi state.

## 10. Giới hạn kiểm chứng

- **NV:** iOS build/runtime, TalkBack, VoiceOver, bàn phím vật lý, reduced motion, real device, camera/audio/QR hardware, release build/AOT fixture exclusion, profile direct preview-route access, device System Theme switch, kiểm contrast định lượng toàn bộ màn, 21 màn ở mọi tổ hợp landscape/200%/keyboard/Dark.
- Ảnh Figma là raster không có Inspect, font/assets gốc hoặc kích thước logical chính xác; so sánh là bố cục/hierarchy/token và sai khác dễ quan sát, không pixel-perfect.
- Các screenshot `build/screenshots` nằm trong thư mục build và có thể bị xóa; chỉ là bằng chứng tái sử dụng của stage, không đại diện runtime mới của QG2. Source hiện tại không có tracked changes lúc bắt đầu audit; các ảnh stage cũ không tự chứng minh trạng thái Dark sau Stage 10.2.
- QG1 H1–H2, M1–M4, L1 được giữ nguyên. Không chạy lại architecture audit, không tạo test/source mới, không tạo RED hồi tố. TDD skill chỉ dùng để đánh giá seam/giới hạn test; trạng thái các behavior cũ không được nâng lên `TDD Verified` từ kết quả pass hiện tại.

## 11. Prioritized Remediation Plan (đối chiếu QG1)

| Ưu tiên sau audit | Việc cần làm | Quan hệ QG1 |
|---|---|
| P0 | Sửa **H-UI1** và kiểm Dark trên tất cả màn/call site dùng nền pastel; đo contrast text/non-text và chạy lại các luồng EN/ZH ở thiết bị. | Mới QG2; QG1 chỉ nêu potential Dark risk, nay đã verified. |
| P0 | Sửa matrix default/preview và test Vocabulary Result warning/assertion trước khi dùng suite làm gate. | **H1/H2** của QG1, không mở finding trùng. |
| P1 | Chuẩn hóa bottom nav giao diện, selected semantics, hitbox và behavior tại bốn màn; regression tests qua UI seam. | **M-UI1** xử lý cùng **M3** của QG1. |
| P1 | Hoàn thành Dark/landscape/200% và TalkBack/VoiceOver matrix cho các màn chưa được runtime kiểm, kiểm profile direct preview route và release artifact khi có môi trường. | Lấp **NV/PR**, chưa coi là defect đã xảy ra. |
| P2/theo phase | Chuẩn hóa preview cross-feature/public contracts và router khi integration được duyệt; đồng bộ docs, cân nhắc dependency thừa. | **M1/M2/M4/L1** của QG1; không nằm trong remediation của audit này. |

## 12. Kết luận Quality Gate 2

**Fail cho UI & Functional Audit Phase A hiện tại.** Phần lớn flow preview có bằng chứng widget pass và các màn Light theo cấu trúc Figma, nhưng lỗi đọc chữ Dark Mode **High** đã được tái hiện trên nhiều màn đã triển khai; QG1 H1/H2 cũng chưa được xử lý. Kết luận này chỉ áp dụng phạm vi Quality Gate 2, không nói backend/auth hoặc Phase B đã hoàn thành. Dừng tại báo cáo này; không sửa code/test/design system, không stage/commit/push và không chuyển Quality Gate 3/Phase B.
