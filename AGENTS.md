# LINGOLENS — Agent instructions (v0.4)

## Required startup
- Follow the user's scope and applicable nested AGENTS.md. Preserve unrelated changes. Required architecture: Feature-First + Clean Architecture (Data, Domain, Presentation) + Riverpod state/DI.
- Read `docs/PROJECT_MAP.md` to locate code, then `docs/ARCHITECTURE.md` before implementation. For any UI task, read `design-system/lingolens/MASTER.md` and the relevant `design-system/lingolens/pages/<page>.md` if present **before editing code**. Inspect every relevant task-attached design image or accessible design reference before editing UI. The image is required input for a task that requests implementation from an image, not a replacement for the master.
- Requirements govern behavior; task images govern screen-local visual intent; approved master governs shared visual tokens/components; approved page overrides govern explicit local exceptions. Architecture, security and accessibility still apply. Follow the conflict policy in MASTER §1.1. Do not silently choose conflicting requirements or invent contracts.

## UI-first development policy
- Follow the current phase and screen order in `docs/DEVELOPMENT_ROADMAP.md`. The approved sequence builds Figma-backed UI before backend requirements and production integration; deferring implementation does not cancel confirmed product requirements.
- During UI-first work, implement screen composition, accessible interactions, localization, responsive behavior and confirmed basic validation. Keep presentation-only screens in Feature-First modules; add Clean Architecture layers and Riverpod state only for real responsibilities.
- Keep mock data in clearly named preview fixtures or test fixtures. Do not treat fixtures as domain entities, API contracts or production data; do not scatter sample values through widgets or create fake repositories/data sources without a real test or adapter seam.
- Preview states may show loading, error, empty, populated and designed success layouts. Keep them isolated from production flows; never create fake authentication success, sessions, tokens or persisted credentials.
- A development-only navigation entry may be added only when the task authorizes it. Gate approved preview routes with `kDebugMode`, label their fixture-based purpose, and keep them absent from release builds. They are not Guest Mode or a production authentication bypass. See `docs/ARCHITECTURE.md` for the proposed preview seam.
- Build production integrations only in the roadmap's integration phase after the relevant contracts are approved. Report UI implementation/verification separately from integration and full-feature completion.

## Route skills by task
Read actual local `.agents/skills/<name>/SKILL.md` and required references before applying any skill. Inspect its prerequisites and follow its workflow. Names below reflect the supplied installed folder listing, not verified versions. Use only relevant skills; do not load everything. Do not edit third-party skills or overwrite the master with generated suggestions. If a required skill is unavailable, report it and use an available equivalent or resolve the blocker before affected work.

| Task | Skill routing |
|---|---|
| New or changed UI, including screenshot-to-code | `ui-ux-pro-max` required; `design` or `ui-styling` when relevant |
| Shared design tokens/components or approved system changes | `design-system` plus `ui-ux-pro-max` |
| Ambiguous requirements | `grill-with-docs` or `grill-me` as appropriate; `to-spec` for substantial agreed requirements |
| Feature boundaries / new public contracts | `codebase-design` when relevant |
| New or changed testable behavior | `tdd` is required; follow the Test-Driven Development Policy below |
| Bugs | `diagnosing-bugs`; `tdd` for regression coverage |
| Session transfer / unfinished work | `handoff` |
| Technical research | `research` when needed |

## Test-Driven Development Policy

For testable business logic, validation, state management, controllers, repository contracts, routing behavior, UI interactions, and regression fixes, read and apply the local `tdd` skill. Work in small vertical slices and test through the relevant public behavior.

### RED

- Write the behavior test before its implementation and run it.
- Confirm the failure has the expected cause, preferably an assertion showing the behavior is not yet met. Environment, Sandbox, SDK, and dependency failures are not valid RED results.
- Do not write the full implementation before confirming RED.

### GREEN

- Add the smallest implementation that satisfies the test, then rerun the relevant test and confirm it passes.
- Keep the test's expected behavior intact; do not weaken or rewrite the assertion merely to make the current implementation pass.

### REFACTOR

- After GREEN, improve structure only when there is a concrete benefit; avoid mechanical changes and unnecessary abstractions.
- Rerun relevant tests after a refactor. If no improvement is needed, report `REFACTOR: Not Required`.

### Testing scope and verification

- Use unit tests for business rules, widget tests for UI behavior and interactions, and integration tests when a real flow across modules or systems needs verification.
- For UI, prioritize important interactions, navigation, validation, responsive layout, and accessibility. Small decorative or individual token-value changes do not require a separate test by default.
- Report RED, GREEN, and REFACTOR from commands actually run. If tests cannot run, report TDD as blocked or pending verification. Do not claim TDD completion without the relevant test results.
- Run `flutter analyze` and relevant `flutter test` before acceptance. Keep TDD within the requested scope and avoid speculative code.

## Scoped execution
1. Check git status, relevant instructions and task inputs. Identify target feature, acceptance criteria, and applicable skills. For image-driven UI, identify each image's screen/state, composition, component mapping, interactions explicitly requested vs inferred, and unknown assets/measurements. If a required image is absent, inaccessible or ambiguous, ask for the reference or clarification before affected visual implementation. If no new design is requested, reuse approved visual rules; non-UI work does not require images.
2. Start with map, names/symbol search and actual target feature code/tests. Read necessary shared tokens, existing UI components, routes, providers, public contracts and their affected callers; check package versions as relevant. Do not re-read the entire repository or all skills by default. If map is stale, verify actual paths and update affected entries. Expand discovery when dependencies, security, shared state, language isolation, migrations or unknown impact require it.
3. Resolve meaningful design conflicts before affected edits; use approved tokens to normalize harmless screenshot raster/scale differences. No global visual changes merely to match one image. Reuse shared UI and feature-local compositions. Do not hardcode sample values, fake success, or invent unspecified backend behavior. Follow MASTER §9 and ARCHITECTURE for implementation.
4. Format changed Dart code, run `flutter analyze` and relevant `flutter test`; broaden tests for shared changes. For UI, compare rendered screenshot(s) with supplied reference at comparable logical viewport and state when runtime is available. Verify responsive layout, semantics, edge states and behavior; report any visual deviations and unavailable checks. Goldens use approved deterministic references; never bless a failing golden automatically. Review git diff for scope, regressions and secrets.
5. Update PROJECT_MAP only for verified durable topology/contracts; update MASTER or page override only for approved design decisions. Persistent reference files are optional and user-authorized; do not store every chat image, transient prompt, or task log. Use handoff for unfinished work when appropriate.

## Final report
Include scope/files changed, skills actually read/applied, reference image/screen(s) and states used, any assumptions/conflicts/deviations, tests and actual results, visual comparison evidence or why unavailable, and outstanding blockers. Never claim full compliance, pixel-perfect output or passed tests without verification.
