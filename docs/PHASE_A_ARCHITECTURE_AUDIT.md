# LINGOLENS — Phase A Quality Gate 1: Architecture & Code Audit

**Ngày audit:** 2026-12-12

**Phạm vi:** Toàn bộ mã Flutter và test hiện có theo feature; chỉ đánh giá kiến trúc, chất lượng code và bằng chứng kiểm thử. Không remediation, UI audit hay chuyển Phase B.

**Chuẩn đối chiếu:** `AGENTS.md`, `docs/ARCHITECTURE.md`, `design-system/lingolens/MASTER.md`, `docs/PRODUCT_SPEC.md`, `docs/PROJECT_MAP.md`, `docs/DEVELOPMENT_ROADMAP.md`.
**Skills đã đọc/áp dụng:** `.agents/skills/codebase-design/SKILL.md` và `DEEPENING.md` (đánh giá interface, seam, locality); `.agents/skills/tdd/SKILL.md`, `tests.md`, `mocking.md` (đánh giá test và RED/GREEN). Không dùng skill để tạo test mới.

## 1. Executive Summary

**Kết luận Quality Gate 1: Conditional Pass.** Cấu trúc Feature-First và app/core separation phù hợp giai đoạn UI-first. Preview routes được bảo vệ bằng `kDebugMode` **và** compile-time opt-in. State cục bộ, Riverpod shared state, theme và localization có ownership nhìn chung rõ. Chưa thấy bằng chứng về fake authentication, session hoặc backend trong các production routes hiện tại.

Hai vấn đề cần xử lý trước khi dùng kết quả test làm gate cho Phase B: lệnh chạy **toàn bộ test với preview define** hiện kết thúc thất bại với 22 test trong `app_test.dart` vì initial route thay đổi; một test Vocabulary Result có assertion bị nhiễm bởi SnackBar cũ và phát cảnh báo hit-test. Các khoản nợ khác là phụ thuộc fixture giữa feature, router preview tập trung quá lớn, navigation UI lặp, và tài liệu bản đồ/spec chưa đồng bộ. Không phát hiện Critical. Conditional Pass **không** có nghĩa Phase B đã được phép bắt đầu hoặc tính năng đã tích hợp production.

### Phân loại bằng chứng

- **Verified finding:** được tái hiện bằng lệnh test hoặc đối chiếu mã và vị trí cụ thể bên dưới.
- **Potential risk:** mã cho thấy khả năng lỗi hoặc chi phí thay đổi, nhưng audit này chưa chứng minh lỗi runtime; ghi riêng, không tính như failure đã xảy ra.
- **Deferred feature:** Data/Domain, backend, auth, AI, persistence, JA/KO và xác minh iOS thuộc các phase sau theo roadmap; không tính là lỗi Phase A.

## 2. Architecture Compliance

| Chủ đề | Kết quả và bằng chứng |
|---|---|
| Feature-First / Clean Architecture | `lib/features/` chia theo auth, onboarding, learning_environment, home, camera, vocabulary, flashcard, community, profile và notifications. Hiện là các slice Presentation-only có trách nhiệm UI/preview; không có layer Data/Domain rỗng hay repository giả. Phù hợp `ARCHITECTURE.md:52-62` và UI-first policy. |
| Dependency direction | `lib/core/design_system/` không import app/feature (quét import); `lib/app/app.dart:8-29` là composition root, `lib/app/router/app_router.dart:28-390` phối hợp route và dispose router. Feature không gọi data source/backend. Có cross-feature imports vào **Presentation preview của feature khác** (Finding M1); đây là seam chưa sạch cho integration, chưa phải lỗi runtime được chứng minh. |
| State ownership/lifecycle | Local state cho form, search, tabs, camera selection và flashcard (`community_page.dart:43-48`, `flashcard_page.dart:27-32`). Riverpod cho reactions, notification read state và app theme (`community_preview_reactions.dart:6-45`, `notification_preview_read_state.dart:4-39`, `app_theme_mode.dart:4-13`). `app_router.dart:390` đăng ký dispose. State preview chỉ tồn tại trong memory/provider scope; không thấy persistence. |
| EN/ZH isolation | Reactions dùng key `language:postId` (`community_preview_reactions.dart:17-42`); notification reads map theo `languageCode` (`notification_preview_read_state.dart:4-32`); Home goals tách `goalEn`/`goalZh` (`app_router.dart:501-526`). Widget suite preview có coverage cho các luồng này; chưa chứng minh isolation cho production asynchronous responses vì integration deferred. |
| Navigation architecture | Production chỉ có Welcome/Register/Login (`app_router.dart:37-69`). Preview routes đều nằm dưới `if (previewEnabled)` với `previewEnabled = kDebugMode && previewOptIn` (`app_router.dart:28-35,70-383`). Router tạo nhiều callback chéo feature; quy mô và query-state coupling được nêu ở Finding M2. |
| Shared components / tokens | Theme/tokens tập trung ở `lib/core/design_system/`; `AppTheme.light`/`dark` ở `app_theme.dart:7-179`. Bell tái sử dụng từ Notifications feature (`notification_bell.dart:6-57`). Bottom navigation lại có bốn implementation riêng (Finding M3). Raw `Color(0x...)` duy nhất quét được trong feature là màu nhãn Google tại `login_page.dart:106`; không có bằng chứng nó gây vi phạm token hệ thống. |
| Localization/theme | `app.dart:16-24` cố định UI locale `vi`, dùng generated ARB delegate và Riverpod `ThemeMode`; ngôn ngữ học được truyền riêng theo route/fixture. `app_theme.dart:8-65` sinh Dark từ seed đã phê duyệt. Chưa kiểm tra contrast từng màn Dark; đây là giới hạn UI audit, không kết luận lỗi ở đây. |
| Preview safety | Route opt-in chỉ ở debug; startup mặc định `/` (`app_router.dart:28-35`). Widget test opt-out có tại `choose_language_page_test.dart:123-136`; roadmap ghi nhận một profile APK opt-out trước đây (`DEVELOPMENT_ROADMAP.md:131`). Audit này **không** build release/profile mới hoặc kiểm tra AOT tree shaking. Các widget/fixture preview vẫn được import trong source và chỉ được gọi từ route preview; khả năng fixture code nằm trong artifact release chưa được đo. |

## 3. Findings

### Critical

Không có finding Critical có bằng chứng trong phạm vi audit.

### High

#### H1 — Combined preview suite thất bại do hai chế độ startup bị trộn (Verified)

**Evidence:** `app_router.dart:28-35` chuyển initial route từ `/` sang `/__preview/choose-language` khi define bật. `test/app_test.dart:15-20,23-34,38-48` và các test sau đó dựng `LingoLensApp` rồi tìm Welcome/Register/Login từ startup mặc định. Lệnh `flutter test --dart-define=LINGOLENS_ENABLE_UI_PREVIEW=true --reporter expanded` trả exit 1: **214 pass, 22 fail**; cả 22 failure thuộc `test/app_test.dart`, với failure đầu tiên ở line 20 (`find.text` Welcome không thấy) và các failure tiếp theo gồm `ensureVisible: Bad state: No element`. Chạy `flutter test test/app_test.dart --reporter compact` không có define: **30/30 pass**. Toàn default suite: **37/37 pass**.

**Impact:** Lệnh `flutter test` toàn bộ dưới preview define không thể làm gate xanh; 22 failure là xung đột cấu hình test, chưa chứng minh regression của app/feature. Dễ che lỗi preview thật trong log và tạo báo động sai.

**Đề xuất:** Xác định rõ hai test matrix: default production-startup tests và preview opt-in tests. Cho `app_test.dart` dùng startup seam cố định/override router phù hợp hoặc chỉ chạy ở cấu hình mặc định; chạy feature preview suites dưới define. Thêm kiểm tra CI cho cả hai matrix và kỳ vọng route opt-out/opt-in rõ ràng. Không thay đổi production startup để làm test pass.

#### H2 — Test Vocabulary Result có false-positive assertion và tap bị chặn (Verified test defect; runtime impact chưa xác định)

**Evidence:** `test/features/vocabulary/presentation/vocabulary_result_page_test.dart:77-105` gom sáu action vào một vòng lặp, `tap`, chỉ `pump()` một frame, rồi mỗi lần tìm cùng một thông báo pending. Trong đó `vocabularyFlashcard` được đưa vào nhóm “non-integrated” ở line 93 dù `vocabulary_result_page.dart:74-75,486-489` nối action này với `onFlashcard`, và `app_router.dart:208-213` push route Flashcard. `vocabulary_result_page.dart:84-89` hiển thị SnackBar cho các action pending trước đó. Combined run báo warning tại test line 100 khi tap **“Quét đồ vật khác”** ở offset `(193, 760)`: hit-test trúng lớp `RenderBlockSemantics`/`RenderAbsorbPointer` thay vì widget đích; test vẫn pass.

**Impact:** Assertion có thể pass nhờ SnackBar còn hiện từ action trước, kể cả khi action hiện tại không thực hiện; tap cuối không được xác nhận là đã tới nút. Bằng chứng hiện tại **không** chứng minh nút bị hỏng khi người dùng thao tác bình thường; nó chứng minh test này không kiểm tra đáng tin cậy hành vi đã đặt tên.

**Đề xuất:** Tách test cho từng hành vi với app state mới. Flashcard phải assert điều hướng/thẻ đích; mỗi pending action phải assert feedback mới sau một tap thực sự hit target. Đợi/ẩn SnackBar và hoàn tất animation trước khi tap nút footer tiếp theo; không tắt warning bằng `warnIfMissed: false` để che vấn đề.

### Medium

#### M1 — Interface giữa feature bị buộc vào kiểu và nội dung preview (Verified structural debt)

**Evidence:** `learning_environment/presentation/pages/switch_environment_page.dart:3,17-18` và `profile/presentation/pages/profile_page.dart:5,26` khai báo input bằng `HomePreviewData`; `flashcard/presentation/pages/flashcard_page.dart:5,19` nhận `VocabularyPreviewData`; `community/presentation/pages/study_friend_chat_page.dart:7,60-69` tự tìm dữ liệu trong `VocabularyPreviewFixtures`; `home/presentation/widgets/home_widgets.dart:6` import bell từ Notifications feature. `app_router.dart:9,17,21` cũng nắm fixture của nhiều feature.

**Impact:** UI-first hiện chạy được, nhưng khi Phase D thay fixture bằng trạng thái thật, thay đổi kiểu preview của Home/Vocabulary có thể lan sang Learning Environment, Profile, Flashcard và Chat. Đây là chi phí migration/seam, **không** chứng minh lẫn EN/ZH hoặc vi phạm Data/Domain hiện tại.

**Đề xuất:** Khi integration được phê duyệt, đặt interface dữ liệu hiển thị ổn định tại feature sở hữu hoặc một view model/public contract tối thiểu; app flow chuyển dữ liệu qua interface đó. Tránh tạo abstraction trước khi có adapter/thực tế biến thiên; không chuyển fixture thành Domain entity hay API schema.

#### M2 — Router preview và query-state orchestration tập trung trong một module lớn (Verified structural debt)

**Evidence:** `app_router.dart:28-390` khai báo production và khoảng hai chục preview route; `app_router.dart:394-526` chứa helper Home/Camera/Switch và `_PreviewGoals`. Các callback tự nối path/query string, ví dụ `app_router.dart:130-148,170-198,394-437`; parsing goal ở `:505-526` mặc định 10 khi thiếu/không hợp lệ.

**Impact:** Mỗi màn hoặc flow mới đòi sửa cùng router và lặp logic truyền `goalEn`/`goalZh`, tăng khả năng một đường điều hướng làm rơi context. Chưa có failure navigation cụ thể được tái hiện trong audit; đây là rủi ro maintainability của preview seam.

**Đề xuất:** Trước integration, chuẩn hóa typed route/context parsing và gom wiring theo flow/module đủ sâu; giữ `app` là nơi phối hợp chéo feature. Không biến query preview thành contract production hoặc tạo router wrapper chỉ để giảm số dòng.

#### M3 — Bottom navigation cùng chức năng có bốn implementation (Verified duplication)

**Evidence:** `home/presentation/widgets/home_widgets.dart:742-855`, `community/presentation/pages/community_page.dart:450-540`, `vocabulary/presentation/pages/vocabulary_library_page.dart:395-450,507-...`, `profile/presentation/pages/profile_page.dart:314-365,438-...` cùng dựng Home/Learning/Camera/Community/Profile. Home dùng `HomeNavItem`, Community dùng `Wrap`, Library/Profile dùng `_Nav` và `Row`; các cách xử lý kích thước chữ/chiều cao cũng khác nhau.

**Impact:** Sửa semantics, touch target, responsive hoặc navigation style phải lặp ở nhiều nơi và có nguy cơ drift. Audit này không thực hiện UI comparison nên không kết luận có sai khác thị giác hoặc accessibility runtime.

**Đề xuất:** Sau Quality Gate 1, nếu được giao remediation, đưa shared navigation interface nhận selected tab và callbacks vào một module phù hợp (`app` shell hoặc core UI primitive thực sự độc lập feature); kiểm tra bốn call sites qua behavior tests trước khi thay. Tránh wrapper chỉ chuyển tiếp không thêm locality.

#### M4 — Tài liệu nguồn sự thật có thông tin topology/status cũ (Verified documentation drift)

**Evidence:** `PRODUCT_SPEC.md:11` còn nói repository là Flutter starter và chưa có flow Dart. `PROJECT_MAP.md:3` header dừng ở Stage 6.1 dù phần đầu ghi Stage 11.1; `PROJECT_MAP.md:59,64-65` vẫn ghi Community/Profile và nhiều tab là tương lai, trái với chính `PROJECT_MAP.md:7-25` và `DEVELOPMENT_ROADMAP.md:270-280`.

**Impact:** Agent hoặc người lập kế hoạch Phase B có thể đọc nhầm status, tạo lại màn hoặc hiểu sai public seam. Đây là lỗi tài liệu, không phải bằng chứng source thiếu tính năng.

**Đề xuất:** Sau audit, đồng bộ các dòng status/topology đã xác minh trong PRODUCT_SPEC/PROJECT_MAP; giữ phân biệt UI Implemented, UI Verified và Integration Pending. Không sửa tài liệu đó trong Quality Gate 1 theo scope hiện tại.

### Low

#### L1 — Dependency chưa có call site (Verified)

**Evidence:** `pubspec.yaml:40-43` khai báo `cupertino_icons`; quét `lib/` và `test/` không có `CupertinoIcons`/import package. `PROJECT_MAP.md` cũng ghi nhận dependency này chưa dùng.

**Impact:** Tăng dependency/lockfile không cần thiết, ảnh hưởng nhỏ; không phát hiện lỗi build.

**Đề xuất:** Chỉ gỡ trong một thay đổi dependency được phê duyệt và chạy lại resolution/verification; không phải điều kiện chặn Phase B độc lập.

### Potential risks riêng, chưa xác nhận lỗi

- **Fixture code trong artifact release:** source route bị guard, nhưng pages có import trực tiếp preview fixtures (`vocabulary_library_page.dart:5-7`, `notifications_page.dart:6-7` và các điểm M1). Profile APK opt-out đã được ghi trong roadmap, còn release artifact/tree shaking hiện tại chưa kiểm. Không kết luận preview route/fixture thực sự rò rỉ sang production.
- **Dark semantics/contrast:** `app_theme.dart:8-65` áp seed Dark trong khi một số widget vẫn dùng `AppColors` trực tiếp (ví dụ `home_widgets.dart:256-350`). Cần UI audit/contrast runtime riêng; không nâng thành defect kiến trúc chỉ từ static scan.
- **Ngôn ngữ route và state cục bộ:** Community cho đổi EN/ZH trong page (`community_page.dart:44,118`) và callback dùng language cục bộ (`:437-440`), còn route builder nắm language ban đầu (`app_router.dart:222-293`). Các test hiện có pass; chưa có bằng chứng state sai sau mọi chuỗi chuyển route. Nên kiểm tra ở integration khi active environment trở thành state thật.

## 4. Test findings và verification evidence

| Kiểm chứng | Kết quả quan sát | Diễn giải |
|---|---|---|
| `flutter analyze` | Exit 0, `No issues found!` | Static analyzer không báo lỗi; không chứng minh architecture/runtime sạch hoàn toàn. |
| `flutter test --reporter expanded` | Exit 0, **37 pass** | Default startup và opt-out smoke tests xanh. Nhiều feature preview tests tự bỏ qua khi define tắt, ví dụ `community_page_test.dart:7`, `vocabulary_result_page_test.dart:8-13`, `responsive_design_audit_test.dart:8-13`; 37 không phải toàn bộ coverage Phase A. |
| `flutter test test/app_test.dart --reporter compact` | Exit 0, **30 pass** | Baseline cụ thể cho nhóm gây 22 failures dưới preview define. |
| `flutter test --dart-define=LINGOLENS_ENABLE_UI_PREVIEW=true --reporter expanded` | Exit 1, **214 pass / 22 fail** | Tất cả failure ghi nhận ở `test/app_test.dart`; đầu tiên `app_test.dart:20`, các test Welcome-first khác thất bại vì initial route preview. Một warning hit-test ở `vocabulary_result_page_test.dart:100`; không được tính là failure bởi Flutter test. |

**Tổ chức/chất lượng test:** Test nằm theo feature Presentation và dùng widget seam thực, kiểm tra navigation, EN/ZH, responsive và pending feedback. Điểm yếu là test matrix dùng compile-time define để đăng ký hoặc bỏ qua test (`test/features/...`), nên cần chạy hai cấu hình có chủ đích; H1 cho thấy một lệnh gộp sai matrix. H2 là test implementation/temporal coupling rõ ràng: nhiều action nối tiếp dùng cùng SnackBar assertion, không kiểm tra outcome mới cho từng action. `choose_language_page_test.dart:123-136` chứng minh không thấy Choose Language sau route invalid nhưng chưa assert cụ thể route error/startup path; đây là coverage giới hạn, không phải bằng chứng route leak.

**TDD evidence:** Roadmap có mô tả RED/GREEN từng stage (ví dụ `DEVELOPMENT_ROADMAP.md:129,141,155,171,289-297`) và phân loại vài test Test-after/RED Not Verified. Audit này chỉ thấy source/test hiện tại và kết quả GREEN/current failures; không có log RED gốc cho từng slice trong repository được đối chiếu. Vì vậy không nâng bất kỳ behavior nào lên trạng thái **TDD Verified** chỉ nhờ test hiện pass và không tạo RED hồi tố. Với H1/H2, đây là audit/test finding, không phải một TDD cycle mới.

## 5. Giới hạn kiểm chứng

- Không build/run release hoặc profile mới, không kiểm artifact AOT, iOS, TalkBack/VoiceOver, camera hardware, backend hay production auth. Profile opt-out là bằng chứng lịch sử trong roadmap, không phải kết quả audit runtime mới.
- Không có task-attached design image cho audit này; không so sánh screenshot/Figma và không đưa kết luận UI fidelity, contrast hay responsive pixel-level. Widget test responsive có chạy trong suite preview nhưng audit không kiểm trực quan từng trạng thái.
- Không có test coverage/mutation report, CI config hoặc RED logs được đối chiếu đầy đủ. Static import/dependency scan chỉ chứng minh các đường import hiện thấy, không chứng minh không tồn tại mọi dead code hoặc secret.
- Lệnh Flutter ban đầu trong sandbox dừng trước khi chạy vì Git của SDK `C:/flutter/flutter` báo `dubious ownership` dưới `CodexSandboxOffline`; các lệnh verification sau đó chạy ngoài sandbox với approval và cho kết quả nêu trên. Đây là trở ngại môi trường, **không** phải RED của TDD hoặc app failure.

## 6. Prioritized Remediation Plan

1. **P0 — Test gate:** Tách matrix default/preview; sửa H1 để cả hai cấu hình có lệnh pass có chủ đích. Sửa H2 bằng các test độc lập, assert Flashcard navigation và xác nhận pending tap thật sự trúng control. Chạy lại đúng hai matrix và `flutter analyze` sau khi sửa.
2. **P1 — Chuẩn bị seam cho integration:** Khi có approved contracts ở Phase B/D, thay cross-feature preview types bằng interface dữ liệu hiển thị đủ ổn định; kiểm lại EN/ZH isolation và state lifecycle. Giữ fixture trong preview/test.
3. **P1 — Giảm navigation drift:** Rà soát `_PreviewGoals`/route callback duplication và bốn bottom navigation implementations; chọn shared module có interface nhỏ nhưng mang đủ hành vi, với regression tests tại seam người dùng nhìn thấy.
4. **P2 — Đồng bộ docs/dependencies:** Cập nhật PRODUCT_SPEC/PROJECT_MAP status cũ và cân nhắc gỡ `cupertino_icons` chưa dùng trong task dependency riêng.
5. **Trước release, ngoài Quality Gate 1:** Chứng minh profile/release route exclusion và artifact fixture behavior ở current build; hoàn thành UI accessibility/contrast audit và platform verification theo roadmap.

## 7. Kết luận Quality Gate

**Conditional Pass trong phạm vi architecture/code audit.** Không thấy sai lệch Critical hoặc lý do phải tạo Data/Domain/Backend sớm. Source preview routing có safeguard đúng theo code và default app/test đều hoạt động. Tuy nhiên suite gộp không xanh và một test có thể pass sai, nên kết quả kiểm thử hiện tại chưa đủ để tuyên bố Phase A hoàn toàn đạt gate. Cần xử lý P0 và xác minh lại trước quyết định chuyển Phase B. Audit dừng tại Quality Gate 1; không thực hiện remediation, UI audit, stage/commit/push hay bắt đầu Phase B.
