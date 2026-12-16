# Phase C1 — Account and Learning Environment local implementation

**Status (2026-12-15):** Completed — Owner Accepted (Local Verified). C0 is Completed — Owner Accepted (Local Verified). Phase B Final Quality Gate remains Conditional Pass for provider-independent work. This document is implementation evidence for the limited C1 slice, not Authentication, Flutter integration or production readiness.

## Scope and traceability

| Slice | Baseline | Implemented behavior | Limit |
|---|---|---|---|
| Internal Account access | B1.1 internal identity and Active access; B4 Identity ownership; B5 `account` | UUID Account record independent of any provider ID; account-scoped status check and lock before environment operations | Test-only actor fixture; no registration, provider mapping, session, login or public Account route |
| First/add Environment | B1.2-01/02/04; B2 E01/E02; B5; B6 E02 | EN/ZH/JA/KO, explicit Goal 5/10/20 and first learning zone, one live account/language, initial Calendar and Goal, first active atomically; additional environment stays inactive | No Goal update, Environment deletion or learning-day calculation |
| Owned list | B1.2-05; B2/B6 E01 | Only live environments owned by the actor with initial Goal and active flag | No Progress summary or public E01 HTTP route |
| Active switch | B1.2-03/05; B2/B6 E03 | Exact owner/live target, monotonic context version, current selection no-op, stale version conflict; old context remains invalid after switching back | No Flutter unsaved-work interaction or public E03 HTTP route |
| Idempotent create | B1.2-01c; B5 `operation_receipt`; B6 E02 | Key scoped to Account and operation; semantic digest; replay returns accepted identity after rechecking Account; different intent conflicts; effect and receipt share transaction | Local 24-hour receipt window is provisional. B8-D04 must approve retention/deletion before a public route is exposed. |

The C1 Prisma migration `20261215145644_c1_account_environment` adds only `account`, `learning_environment`, `active_environment`, `environment_goal`, `learning_calendar` and `operation_receipt`. Reviewed SQL enforces supported languages, Goal values, one live Environment per Account/language, composite same-owner active selection, context/Goal checks and receipt uniqueness. Identity, Environment and Progress remain separate Nest modules; `environment-lifecycle` coordinates one PostgreSQL transaction through their public services. `AppModule` registers these services without a C1 controller.

## Local verification

Migration applied to distinct development and test PostgreSQL instances; Prisma Client generation and schema validation succeeded. `npm run build` passed. `npm test -- --runInBand`: 6/6 unit tests. `npm run test:int`: 10/10 real-PostgreSQL tests (8 C1, 2 C0). `npm run test:e2e -- --runInBand`: 3/3 C0 HTTP tests; no C1 business route exists. `npm run lint` passed after clearing the C1 warning. These checks do not exercise an authenticated HTTP request or Flutter.

TDD evidence: first-create atomicity, additional-language ownership/listing and exact context switching each had a focused assertion fail against an intentionally missing operation and then pass after implementation. Rollback, invalid input/status, concurrent duplicate, replay, SQL CHECK/FK/partial-unique, and switch-away/back tests were added after implementation and are classified as test-after. A C1 module-wiring regression produced a real E2E RED (`CreateEnvironmentFlow` DI token undefined from `import type`), then GREEN after runtime imports. No test result is used to claim Authentication compatibility.

## Security and repository review

`npm audit` reported 27 installed-tree findings (3 low, 19 moderate, 5 high). `npm audit --omit=dev` reported 3 high entries on one `effect@3.20.0` ReDoS chain surfaced through Prisma's optional CLI peer graph. `undici` and `tmp` high findings are in the development `@nestjs/mau` tree. C1 has no public business endpoint or untrusted-input path to this dependency, so these advisories do not block local C1. Review and remediate against supported versions before external deployment or production build; no forced upgrade was made.

Root Git tracks existing Flutter/docs changes and sees `BE/` as untracked. `BE/be-db/` has a nested Git repository on `main` with no commits and no remote; all Backend files are untracked there. Future version-control integration needs an explicit repository decision so Backend files are not silently omitted or added as a gitlink. No repository structure was changed, and nothing was staged, committed or pushed.

## Remaining gates

Authentication Provider/P1/I1/D1/F01–F07 remain unresolved in B3. Public E01/E02/E03 routes require an approved real authorization/session boundary; test actor fixtures cannot supply it. B8-D04 receipt retention and account/environment deletion policy remain pending. E04 Goal change, E05 Environment deletion, learning-day transitions, Progress summary and other Phase C slices remain separate. C2 begins by separate owner authorization; the C1 evidence and gates above remain unchanged.
