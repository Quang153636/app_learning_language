# D9D — Progress Calendar and Timezone local Backend implementation

**Owner acceptance 2026-12-21:** P04/P05 Backend is Owner Accepted — Scoped Local Verified. Flutter Calendar/Timezone binding and UI remain Pending for D10 Settings. The prior Owner review pending line below records the pre-acceptance checkpoint.

**2026-12-20 · Conditional Pass — scoped local Backend automated verification; Owner review pending.** The Owner approved Batch A of [D9 Completion](PHASE_D9_COMPLETION_OWNER_DECISION_BATCH.md). P04/P05 are now real guarded Backend HTTP routes and a separate [OpenAPI overlay](PHASE_D9D_LOCAL_OPENAPI_OVERLAY.json) covers exactly these two operations. Flutter has no Calendar/Timezone UI or runtime binding; D10 Settings remains the proposed UI receiver. No production gate is closed.

| Operation | Implemented local contract | Limit |
| --- | --- | --- |
| P04 `GET /api/v1/me/learning-calendar` | Opaque session/ACTIVE Account, Account-wide read with no Environment context header; strong `"calendar-N"` ETag. DTO has `currentZone`, `pendingZone`, transition start/end, version and nullable persisted current day. The query leaves day count and calendar version unchanged. | Before E02 initializes the calendar, return Owner-approved `409 CALENDAR_NOT_INITIALIZED`. No day is fabricated on GET. |
| P05 `PUT /api/v1/me/learning-timezone` | Same guard, valid IANA `zone`, required `If-Match: "calendar-N"`; 200 returns the same DTO/ETag. Missing/malformed version and zone give 400; stale version/pending transition give distinct 409 codes. Compare-and-swap accepts one concurrent change; Backend owns old-day boundary and transition of at least 24 hours. | Does not calculate XP/Goal/Streak on Flutter, rewrite accepted history or create an Environment context. No UI exposed. |

**DTO example, synthetic:** P04 before any day returns `{ "currentZone":"Asia/Ho_Chi_Minh", "pendingZone":null, "transitionStartedAt":null, "transitionEndsAt":null, "version":1, "currentDay":null }` with `ETag: "calendar-1"`. After P05 to `Asia/Tokyo` at the controlled clock, it returns current zone unchanged, pending zone `Asia/Tokyo`, version 2, transition start/end and the persisted old-zone day. UTC instants and decimal-string day ordinal come only from Backend.

## RED–GREEN evidence

| Behavior/seam | RED observed | GREEN observed | Status |
| --- | --- | --- | --- |
| P04 PostgreSQL read | Focused integration: `calendar.readCalendar is not a function`; 1 failed/6 passed | Same suite 7/7; two reads left `learning_day=0`, version 1 | TDD Verified |
| P05 state/transition | Focused integration: old `LearningDayState` lacked calendar fields; 1 failed/7 passed | Same suite 8/8; pending Tokyo, old day and ≥24h end match controlled time | TDD Verified |
| Stale version precedence | Focused integration expected `CALENDAR_CONFLICT`, got `TIMEZONE_TRANSITION_PENDING` | Same suite 8/8 after checking version first | TDD Verified |
| P04 HTTP guard/DTO | Focused E2E expected 401, got 404 route absent | Focused E2E 1/1; 401 without session, 200/ETag with session, no day write | TDD Verified |
| P05 HTTP guard/DTO | Focused E2E expected 400, got 404 route absent | Focused E2E 1/1; 400 malformed/missing version or invalid IANA, 409 stale/pending, 200 DTO/ETag | TDD Verified |
| Concurrent P05 and OpenAPI response schema | Added after core implementation | Integration 9/9; E2E response validated against overlay | Regression evidence; no separate RED claim |
| Account without E02 | Integration expected `CALENDAR_NOT_INITIALIZED`, got `CALENDAR_MISSING`; HTTP expected 409, got 500 | Integration 10/10 and focused HTTP 1/1; P04/P05 both return 409 without writing calendar/day | TDD Verified; Owner-approved edge contract |

**Final checks after the pre-E02 decision:** Prisma validate Pass; dev migration status 31 current; live schema diff `No difference detected` and no schema/migration source change; Backend build Pass, lint Pass, unit **79/79**, PostgreSQL integration **155/155**, HTTP E2E **31/31**, integration then E2E sequentially on synthetic test data. New contract checker **2/2**; existing C7 **30/30**, D7 **10/10**, D9A **2/2**, D9B/C **4/4** rerun. `git diff --check` found no whitespace error; Git index remains unchanged. No Flutter application source changed, so Flutter regression was not rerun for this increment. No Cloud call, dev Account creation or dev deletion.

**Open:** D10 Settings UI, Android manual verification, B3/B8, QG-01, provider/backup deletion and production operations remain open. A 200 P05 response confirms calendar state, not completion of any provider or account lifecycle work. Final regression counts are recorded below after the no-Environment contract change.
