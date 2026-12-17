# LINGOLENS — Design System

> Version: 0.4.0 | Status: Approved baseline for MVP | 2026-12-09
> Scope: Mobile UI, Flutter, Feature-First + Clean Architecture + Riverpod, light theme.
> Audience: Designers, developers, reviewers and AI coding agents.

## 1. Purpose and source of truth

LINGOLENS is an AI-assisted language learning application that converts everyday objects into vocabulary and supports independent learning environments for English (EN), Simplified Chinese (ZH), Japanese (JA) and Korean (KO).

This document defines the shared visual and interaction contract, not backend architecture or a product requirements document. MUST/SHOULD/MAY denote mandatory/recommended/optional rules once this baseline is approved.

Sources: nine supplied Figma screenshots (01, 02, 05, 06, 07, 08, 10, 11, 16); [Matt Pocock Skills](https://github.com/mattpocock/skills); [UI UX Pro Max](https://github.com/nextlevelbuilder/ui-ux-pro-max-skill). Repository READMEs were consulted; no skill generator was executed and no local project source was inspected.

- Approved product requirements govern behavior; this master governs shared UI; approved page overrides govern local exceptions; task-attached Figma exports or screenshots are first-class visual references for the target screen. Follow §1.1 for precedence and conflicts.
- External skill recommendations are advisory and must not replace the approved brand or scope.
- Approval record: the project owner approved MASTER v0.4.0 as the MVP baseline on 2026-12-10. This approval changes its status only; no tokens or design rules were changed.
- Screenshot-derived colors are approximate (compressed raster exports); remaining normalized token values are approved baseline values, not exact Figma variables. Obtain Figma Inspect values before claiming pixel-perfect fidelity.
- Canonical path: `design-system/lingolens/MASTER.md` (already named MASTER.md in the kit). Do not maintain two competing master files.
- Brand spelling: LINGOLENS in documentation; existing Figma wordmark `LingoLens AI` is retained pending brand approval.

### 1.1 Task-attached design reference contract (MUST)

For a new or modified screen requested from a design image, use the actual image(s) attached to the current task (or explicitly identified accessible files) together with this master and any approved page override. Analyze the reference before writing UI code; never substitute a generic UI UX Pro Max-generated layout for an accessible supplied design. The original nine screenshots are baseline examples, not a closed list of permitted screens. New designs can extend screen coverage without changing the global system.

| Concern | Authority |
|---|---|
| User flow, validation, permissions, backend/data behavior | Explicit task requirements and verified existing contracts; an image alone cannot define them |
| Screen composition, hierarchy, ordering, placement, visible copy and local presentation | Current task image(s) and approved screen-specific requirements |
| Shared tokens, typography, component APIs and states | Approved master; approved page override wins only within its declared local scope |
| Engineering, accessibility, platform and data safety | Architecture, verified contracts, accessibility requirements and applicable skills |
| Recommendations or gaps | Relevant installed skills and existing conventions, subject to approved requirements |

- The new task image refines screen-local composition; it is not automatic approval to replace global tokens, unrelated screens or an existing approved page exception. Explicit user approval of an exception must be scoped and documented. Material conflicts (e.g., contradictory layouts, different brand palette, inaccessible controls, incompatible required behavior) require clarification or a documented approved resolution before affected edits. Normalize harmless raster sampling, scaling and compression differences to existing tokens. Never silently disregard the reference. Do not treat a screenshot as exact Figma Inspect data.
- If multiple images are provided, assign each to screen, variant, state or viewport; do not merge unrelated images. Confirm unresolved conflicting variants before affected work. When an attachment is missing or unreadable, request it for the image-driven part; never claim to have inspected it. A UI task without a new reference can use existing approved screens/master if that is the actual user intent. Non-UI changes need no image.
- Preserve visible UI intent, but do not reproduce Figma board backgrounds, numbered frame titles, screenshot padding, OS/editor chrome, or mock fixture data as app layout. Recreate with real Flutter widgets rather than displaying a screenshot as the screen. Use actual available assets; flag unavailable originals and do not invent final assets or fetch new dependencies without approval.
- Missing visual states use master patterns when noncontroversial; missing business behavior is not inferred from a static mockup. Clarify materially ambiguous interactions, routes and contracts. Report assumptions and distinguish approved facts from proposals.

### 1.2 Reference analysis and visual verification

Before editing, make a concise task-local mapping (in working context, not necessarily a new file): reference ID/name and screen/state; target feature and page; viewport/scale known or estimated; regions and reading order; reusable components and semantic tokens; visible strings and dynamic fields; expected interactions, alternate states, assets and unknowns; conflicts and resolutions. Read only the relevant existing code and dependencies using PROJECT_MAP. Map screenshot values to real state, not hardcoded content.

After implementation, compare the app rendering against the supplied image at a comparable logical size/state with controlled fixture data when possible. Check layout order, alignment, spacing, colors, typography, radii, icons/assets, sticky actions, scrolling, safe areas and text scaling. Test interaction and loading/error/empty/disabled states separately. Use Flutter widget/golden tests where appropriate; approve reference goldens deliberately, not by blindly updating them. If runtime/device/font/assets/reference precision are unavailable, report static checks and missing visual validation; never claim pixel-perfect output from raster images alone.

Optional persistence: if future work needs a reference, with user authorization save a stable, sanitized export under a project-owned reference location (e.g. `design-system/lingolens/references/<screen>/`) and link it from the page override. Record date/revision, intended screen/state and provenance if known. Do not copy private screenshots or retain every chat image by default. The repository's master remains canonical; avoid duplicate rule files.

## 2. Design principles

1. Learning first: one dominant next action per screen; camera and review are easy to find.
2. Friendly clarity: light neutral canvas, white cards, rounded corners, restrained elevation, readable type.
3. Consistency: reuse tokens and shared components; differences between language environments are intentional, not separate applications.
4. Progress without pressure: XP, streak, goal and rank communicate progress without shaming users.
5. Trustworthy AI: confidence is not a guarantee of correctness; allow users to choose, edit or retry results.
6. Accessible by default: readable contrast, explicit states, text scaling, semantic controls and predictable motion.

Visual pattern: mobile-first, card-based dashboard, task-focused camera flow, minimal auth forms, centered flashcard. Avoid heavy gradients, glass effects, decorative shadows and unnecessary animation. The violet brand is intentional and must not be replaced by generic design-generator palettes.

## 3. Color tokens

### 3.1 Foundation

| Token | Hex | Role |
|---|---|---|
| brand.primary | #5045E6 | Main CTA, selected controls, navigation |
| brand.onPrimary | #FFFFFF | Text/icons on primary |
| brand.primaryPressed | #4035C5 | Pressed primary |
| brand.primarySoft | #E5E0FC | Language chips, secondary icon surfaces |
| brand.onPrimarySoft | #35249D | Text on violet tint |
| surface.canvas | #F9FBFC | Screen background |
| surface.card | #FFFFFF | Cards and inputs |
| surface.subtle | #F1F4F6 | Neutral icon surfaces, tracks |
| border.default | #E2E6EA | Decorative card boundaries |
| border.control | #7B8794 | Control boundaries when required for identification |
| text.primary | #101828 | Main text |
| text.secondary | #475569 | Supporting content |
| text.muted | #526171 | Captions and hints |
| state.disabledSurface | #E7EAF0 | Disabled controls |
| state.disabledText | #64748B | Disabled labels |
| focus.ring | #5045E6 | Visible focus ring |

### 3.2 Semantic and gamification tokens

| Token | Hex | Role |
|---|---|---|
| success.fg | #166534 | Confirmed, remembered |
| success.bg | #DCFCE7 | Success tint |
| error.fg | #991B1B | Error, forgotten card action |
| error.bg | #FEE2E2 | Error tint |
| warning.fg | #92400E | Due for review, warning |
| warning.bg | #FFEDD5 | Warning tint |
| info.fg | #0E5B54 | Informational message |
| info.bg | #9CF2E8 | Language data isolation notice |
| progress.fill | #0E766E | Daily goal progress |
| progress.track | #E3E7EA | Progress background |
| gamification.streak | #B45309 | Streak icon |
| gamification.xp | #5045E6 | XP icon |
| gamification.rank | #0E766E | Rank icon |

Never communicate selection, error or confidence by color alone. Use labels, icons or explicit state. Do not use pale borders as the only means of identifying an interactive control. Check contrast against the actual composed background: normal text >= 4.5:1, large text >= 3:1, meaningful non-text controls >= 3:1. Disabled controls are exempt from those contrast criteria but should remain recognizable.

### 3.3 Language environments

| Language | Accent | Soft | On accent | Status |
|---|---|---|---|---|
| EN | #5045E6 | #E5E0FC | #FFFFFF | Observed violet direction |
| ZH | #0E766E | #9CF2E8 | #FFFFFF | Observed teal direction |
| JA | #5045E6 | #E5E0FC | #FFFFFF | Proposed brand fallback |
| KO | #5045E6 | #E5E0FC | #FFFFFF | Proposed brand fallback |

MUST keep the global CTA and navigation brand violet unless an approved component override exists. Language accent applies to environment chip, camera hero and selected local decorative surfaces; do not recolor the entire app. ZH review CTA is violet in screen 08; EN review CTA is teal in screen 06. Retain these explicit variants. JA/KO home themes have not been supplied; do not invent distinct palettes without approval. All data-bound progress values come from the active environment, not the screenshot fixtures.

## 4. Typography and localization

Proposed fonts: Inter for Latin/Vietnamese and IPA where glyph coverage permits; Noto Sans SC, Noto Sans JP, Noto Sans KR for corresponding scripts; platform fallback for missing glyphs. Verify actual glyph support, licensing and font asset availability before shipping. Do not fetch fonts at runtime unnecessarily. Font identity cannot be verified from screenshots.

| Style | Size (sp) | Weight | Line height multiplier |
|---|---:|---:|---:|
| display / flashcard word | 32 | 700 | 1.25 |
| screenTitle | 24 | 700 | 1.30 |
| sectionTitle | 20 | 600 | 1.35 |
| cardTitle | 16 | 600 | 1.40 |
| body | 14 | 400 | 1.50 |
| bodyStrong | 14 | 600 | 1.50 |
| button | 14 | 600 | 1.35 |
| caption | 12 | 400 | 1.45 |
| label | 12 | 600 | 1.40 |
| metric | 20 | 700 | 1.25 |

Use logical pixels in Flutter; respect TextScaler, do not globally clamp system text scaling. Allow natural wrapping, flexible height and scroll. Keep vocabulary, IPA, Pinyin, Kana, Hangul and romanization legible. Do not force Vietnamese diacritics or CJK glyphs into tightly clipped line boxes. Use localized resource keys; UI locale and target learning language are separate concepts. Default UI copy is Vietnamese as observed; other UI locales are not established by the screenshots. Use localized number formatting and avoid concatenating translatable sentences. For example, `7 / 10 từ` is dynamic text. Do not hardcode names, XP, rankings or counts.

## 5. Layout tokens

| Group | Tokens (logical px) |
|---|---|
| spacing | 4, 8, 12, 16, 20, 24, 32, 40, 48, 64 |
| page horizontal padding | 16 (compact); 24 (wide) |
| card padding | 16; compact 12 |
| card gap | 12–16 |
| section gap | 24 |
| radius.small | 8 |
| radius.control | 12 |
| radius.card | 16 |
| radius.hero | 24 |
| radius.pill | 999 |
| border.width | 1; selected 2; focus 2 |
| control min height | 48 |
| interactive target | >=48 x 48 |
| icon size | 20 (inline), 24 (navigation), 28 (hero) |
| camera navigation button | 56 |
| progress bar | 8 |
| navigation content height | >=64 plus bottom safe area |

Use flat surfaces by default; subtle card shadow only when necessary (black 5%, blur 12, offset 0/2). Elevated camera action MAY use black 12%, blur 12, offset 0/4. Do not reproduce Figma presentation frame, dotted background, screen numbers or outer mockup shadows as app UI.

Layout: SafeArea, bounded content, scrollable long forms, sticky bottom actions where shown. Bottom CTA must not cover content, keyboard or system gesture areas. Use LayoutBuilder, Flexible, Expanded and Wrap when appropriate. No absolute screenshot coordinates for general layout. Camera overlays are a deliberate exception and must use image-coordinate transforms.

Proposed responsive verification: 320, 360, 390, 430, 600, 768 logical px; portrait primary, landscape safe fallback. At >=600 center constrained task content (max 480 for auth, 720 for dashboards); adapt metric rows/cards rather than stretching everything. At small widths or large text, stack controls and metric cards. Tablet and landscape designs require visual approval.

## 6. Component contracts

| Component | Anatomy / variants | Required behavior |
|---|---|---|
| AppButton | primary, outline, tonal, positive, negative; label + optional icon | enabled, pressed, focused, disabled, loading; preserve size, block duplicate submissions |
| AppIconButton | circular/tonal/plain, 48 target | tooltip/semantic label; close/back/audio/notification/edit |
| AppTextField | label, optional leading/trailing icon, field, supporting/error text | focus, filled, invalid, disabled; preserve input; keyboard next/done; password visibility toggle |
| AppCard | surface, radius, padding, optional header and action | only clickable when it has an action; avoid nested conflicting tap targets |
| LanguageChip | code + label + optional dropdown | active environment, semantic state; wrap when necessary |
| LanguageOptionCard | language code tile, title, script description, selection indicator | radio semantics; active/inactive/not started variants; distinguish proposed vs applied selection |
| GoalSelector | 5, 10, 20 words/day | single select, selected state, recommended hint; actual defaults from product requirements |
| MetricCard | icon, value, label | render data/zero/loading/unavailable without fake metrics |
| GoalProgressCard | heading, count, progress bar, learned/due summary | clamp visual fill to 0..1; handle goal=0 safely; keep actual numbers |
| CameraHeroCard | language tag, headline, description, camera icon, CTA | EN violet/ZH teal; open camera in active language |
| ReviewCard | icon or vocabulary preview, title, detail, action | EN teal CTA / ZH violet CTA; due count from active language |
| CommunitySummaryCard | icon, title, summary, optional rank/member count | content for active language; no unsupported navigation behavior |
| AppBottomNavigation | Home, Learning, Camera, Community, Profile | center camera action; selected tab has text and icon state; no hover dependency; maintain navigation state as agreed |
| StatusChip | confidence, part of speech, language, selected item | compact text, no truncation of essential information |
| DetectionOverlay | bounding box, label, confidence, selected check | support multi-selection when allowed; accessible equivalent list below image |
| VocabularyCard | thumbnail, word, pronunciation, POS, meaning, example, actions | audio states, edit/save/add-to-set feedback; preserve correct language |
| Flashcard | front/back, large term, pronunciation, audio, flip hint | semantic flip action, reduced-motion alternative, previous/next, remembered/not remembered |
| AppFeedback | inline banner, snackbar, empty/error state, loading skeleton | plain-language feedback; retry when relevant; no invented success |

Buttons: primary violet/white; outline white with readable border and dark text; positive green and negative red tonal variants use dark semantic text. Pressed state must not move surrounding layout. Loading keeps accessible label, prevents repeat action and shows meaningful feedback. Form labels remain visible above inputs, not only placeholders. Validate per approved business rules; errors appear close to fields and clear after correction. Checkbox has explicit accessible label and policy links remain independently operable.

Icons: use one coherent outline icon family, e.g. existing Flutter Material Symbols/Icons or a project-approved Lucide package; do not mix styles randomly or use emoji in place of controls. Active navigation MAY use filled variant. Decorative illustrations must be provided as approved assets, not reconstructed by hardcoded drawings.

## 7. Screen-specific rules (from supplied Figma)

These sections serve as embedded page overrides until extracted into `pages/*.md`. Do not duplicate them after extraction.

### 7.1 Welcome — 01 (`welcome.md`)
- Top brand icon + `LingoLens AI`, four-language badge; central rounded illustration of object scanning.
- Main heading, explanatory paragraph, four language chips in wrapping layout.
- Bottom primary `Bắt đầu học`, secondary `Đã có tài khoản? Đăng nhập`.
- No bottom navigation. On compact screens allow scrolling; illustration scales without cropping essential subject.
- Route destinations follow approved auth/onboarding flow; screenshot does not establish exact routing logic.

### 7.2 Register — 02 (`register.md`)
- Back button, centered `Tạo tài khoản`, title and description.
- Full name, email, password, confirm password; visibility toggles; two password requirement chips; policy consent, register, Google sign-up, login link.
- UI shows 8+ characters and uppercase plus number requirement. Do not independently impose other rules; align backend policy with product owner.
- Include invalid, mismatch, submitting, failure and success states. Preserve inputs on recoverable errors; do not log passwords. Google action uses real integration, not mock success. Terms/privacy links require real approved documents.

### 7.3 Choose language — 05 (`choose-language.md`)
- Heading, independent-progress explanation, four single-select cards ordered EN/ZH/JA/KO.
- ZH: simplified Chinese, Pinyin and Hanzi; JA: Hiragana, Katakana and Kanji; KO: Hangul and romanization.
- Daily goal options 5/10/20 words; 10 marked recommended in mockup; initial EN/10 values proposed, not confirmed product defaults.
- Sticky primary `Bắt đầu hành trình`; disable until required selection is valid. Avoid bottom navigation during onboarding.

### 7.4 Home — 06 EN / 08 ZH (`home.md`)
- Header avatar, greeting, active-language chip, notification control with unread indicator.
- Three metric cards: streak, XP, rank. Then camera hero, daily goal card, review card, league/community cards, bottom navigation.
- EN hero `Học từ vựng qua hình ảnh`; ZH hero `Học Hán tự qua hình ảnh`; both `Quét đồ vật ngay`.
- EN violet hero, ZH teal hero; white camera CTA with violet label. Daily progress remains teal. Preserve review CTA variant defined in §3.3.
- Use shared dashboard composition, not duplicate full EN and ZH screens. Mock figures (7 days, 2180 XP, 142 words, etc.) are fixtures only.
- Loading skeleton, new learner zero state, error with retry, no-due-review state; retain independent navigation and language state as product flow dictates.

### 7.5 Switch learning environment — 07 (`switch-language.md`)
- Close, title `Môi trường học tập`, mint information banner, active card, other language cards, confirmation CTA.
- Show progress for each environment independently; existing language has switch action; unstarted language has add affordance.
- Selecting a target is not equivalent to confirming the switch. Cancel must not change active language; exact add-language onboarding flow is TBD.
- On successful switch refresh displayed vocabulary, goal, XP, streak, review and language-specific community. On failure keep last valid environment and report error. Prevent stale asynchronous responses from populating wrong language UI.

### 7.6 AI object detection — 10 (`ai-detection.md`)
- Top close, active language chip, flash control (when hardware/flow supports it); rounded camera/image preview; overlay labels and confidence; result summary and selectable chips.
- Selected box violet + check; unselected box visible against photo. Use scrim/outline where needed for contrast. A list of selectable detected objects is the accessible alternative.
- Bottom `Chụp lại` outline and `Tạo từ vựng` primary; disable generation when selection empty; prevent duplicate requests.
- Boxes must map from source image coordinates to actual preview including resize, crop, rotation and mirroring. Keep labels inside viewport; handle overlaps. Do not hardcode box positions or confidence. Counts must reflect actual results (mockup count and visible boxes may differ).
- Required states: camera permission requested/denied, capture, processing, no objects, results, generation loading/error. Offer retry and relevant settings guidance. No fabricated recognition results. Request camera access when needed and avoid exposing photos in logs.
- Confidence calibration and thresholds belong to AI/product specification, not this visual system; show real available score without claiming certainty.

### 7.7 Vocabulary result — 11 (`vocabulary-result.md`)
- Back, active language chip, edit action. White result card: thumbnail, confidence, POS, word, pronunciation/audio, Vietnamese meaning, example + translation + audio.
- Inline outline actions `Lưu từ vựng`, `Thêm vào bộ`; sticky `Học ngay với Flashcard`, secondary `Quét đồ vật khác`.
- Support saved state, duplicate save handling, missing audio/image, editing and failure states. Never show success until confirmed by application state.
- EN example is `Cup /kʌp/`, meaning `Cái cốc`; sample sentence from Figma is illustrative. ZH/JA/KO result layouts are not supplied; reuse card with locale-specific script/pronunciation slots and verify with product owner. Multiple-result navigation is TBD.

### 7.8 Flashcard — 16 (`flashcard.md`)
- Close, language badge, current/total counter, progress bar. Centered white rounded card with face label, audio, term/pronunciation and flip hint; previous/next controls; bottom two tonal assessment buttons.
- Front shows word, pronunciation, POS as in Figma. Proposed back shows Vietnamese meaning and example, pending design approval.
- `Chưa nhớ` red tonal, `Đã nhớ` green tonal. Selection must have a visible textual meaning; do not frame forgotten words as failure.
- Disable previous at first and next at last where applicable; empty session and completion screen behavior TBD. Assessment persistence and scheduling follow approved learning rules; no invented spaced-repetition algorithm. Do not double-count on rapid taps.

### 7.9 Screens not covered by the original baseline
Login, verification/reset, live camera capture, collections, learning tab, community, profile, notifications, JA/KO dashboards, flashcard reverse/completion are not specified by supplied images. When a new task supplies an image, use §1.1–1.2 to extend screen coverage. Reuse master components; document approved durable exceptions in page overrides. The task image does not automatically approve new business flows or unrequested features.

## 8. Interaction, feedback and accessibility

- Interaction timing proposal: 120–180ms pressed/selection; 200–250ms transitions; flashcard flip 250ms maximum target. Respect OS reduced-motion setting; switch faces immediately when requested. Animation must never delay state updates or trap interaction.
- Show visible focus for keyboard/switch access. Flutter Semantics must identify roles, labels, selected/toggled state and meaningful progress. Screen reader order follows visual reading order; hide decorative images from semantics.
- Provide a text equivalent for bounding boxes, confidence and charts/progress. Audio button has play/stop/loading state; pronunciation text remains available if audio fails.
- Error messages are specific, actionable and localized; persistent errors inline, transient feedback via snackbar; use confirmation for destructive actions only when necessary.
- Test TalkBack/VoiceOver, large text (including 200% where supported), narrow width, keyboard insets, no network, slow network and repeated taps. Never disable accessibility scaling to fix layout.
- Respect system back behavior and preserve input where reasonable. Do not invent confirmation dialogs for every navigation.

## 9. Implementation and skill integration

Follow workspace-root `AGENTS.md` for the shared Skills source, `FE/AGENTS.md` for FE skill routing, and `FE/docs/ARCHITECTURE.md` for Flutter boundaries. For UI work, read `app_learning_language/.agents/skills/ui-ux-pro-max/SKILL.md` (from `FE/`: `../.agents/skills/ui-ux-pro-max/SKILL.md`) and follow applicable workflow/references for Flutter; use Matt Pocock `design`, `ui-styling`, `design-system`, `codebase-design`, `tdd` or other installed skills when applicable to the task. Read each selected SKILL.md before claiming it was applied. Do not assume upstream folder layout or script flags match the installed version. Check prerequisites if invoking a script. Use UI UX Pro Max suggestions as design review and gap-filling guidance, not a new source of product truth. Do not use `--persist`, `--force` or another write mode against canonical design files without explicit authorization; inspect proposed output separately if needed.

Read the attached reference(s), master and relevant page override before coding. Use existing ThemeData, tokens and shared components before creating new ones. Keep feature-specific presentation in its feature; use Riverpod for state and DI without moving domain behavior into widgets. Match layout to reference while retaining accessibility and approved token conventions. Verify actual dependencies before changing shared components.

## 10. Page overrides (optional, only for durable decisions)

`pages/<kebab-case-screen>.md` stores approved local deviations, not a duplicate master. A current task image can be used directly without creating a page file. Create/update a page override only when a lasting exception or screen reference should be recorded and is authorized. Suggested fields: screen/feature, reference and revision (if available), state/viewport, approved visual exceptions (token/component/placement and reason), behavior-spec link, verification expectations, status and approval evidence. Do not mark proposed exceptions as approved. Resolve contradictions with existing overrides before implementation. Never promote a page exception into shared tokens automatically.

## 11. Verification / Definition of Done

- [ ] Relevant current task reference(s) inspected before UI edits; screen/state and component mapping identified.
- [ ] Correct screen composition and active language; no presentation frame artifacts. Conflicts resolved and assumptions recorded.
- [ ] Approved tokens, typography, icon family and shared components used.
- [ ] No hardcoded user values, XP, counts, AI labels, scores or progress.
- [ ] Correct enabled/disabled/focus/loading/error/empty/success states as applicable.
- [ ] No overflow at compact width, large text, keyboard or safe area.
- [ ] Text/non-text contrast verified; touch targets >=48; screen-reader labels tested.
- [ ] EN and ZH appearance and independent progress verified; JA/KO script rendering tested.
- [ ] Camera geometry verified against cropped/rotated preview; accessible selection list tested.
- [ ] Flashcard navigation/assessment and repeated taps tested; reduced motion respected.
- [ ] Auth errors and password visibility/consent tested; no sensitive values logged.
- [ ] Widget tests for shared controls and key interactions; deterministic goldens for approved visual states (fixed fonts, viewport, fake time/data).
- [ ] `dart format`, `flutter analyze`, `flutter test` executed in actual Flutter repo; integration checks where applicable. Commands may be adapted to existing CI.
- [ ] Rendered UI compared with current task image at comparable viewport/state where feasible; report observed differences and unverified checks. Reviewer approval where required; documented exceptions and no unapproved design-system changes.

Suggested test examples: selecting ZH without confirmation leaves EN active; confirming updates home without mixing counts; zero detections disables generate; selecting a detection updates selected count; vocabulary save failure does not display saved state; flashcard flip exposes back content without double assessment; invalid form keeps user input. These are proposed acceptance cases, to be aligned with product rules.

- [ ] Layer imports respect docs/ARCHITECTURE.md; domain is framework-independent, DI wires implementations, feature UI uses shared tokens and no raw data sources.

## 12. Governance and open decisions

Use PR review for token, component and page override changes. Update source references and relevant tests; include reason, affected screens and migration notes. Suggested versioning: patch for documentation fixes, minor for compatible new tokens/components, major for breaking contracts. Design changes must be agreed by the responsible project owner/reviewer.

Pending approval: exact Figma variables, fonts/assets, product spelling, JA/KO accents, dark mode, tablet/landscape layouts, missing screens, flashcard reverse/completion, AI confidence policy, auth requirements, navigation behavior, installed skill versions and exact Flutter filenames and existing repository layout. This document does not certify implementation or accessibility compliance; those require testing the real app.
