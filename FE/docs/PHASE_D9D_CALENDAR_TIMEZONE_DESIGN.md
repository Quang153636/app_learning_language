# D9D — Calendar and timezone contract decision batch

**Historical design checkpoint, 2026-12-20.** The Owner approved Batch A and [D9D Backend implementation evidence](PHASE_D9D_CALENDAR_TIMEZONE_IMPLEMENTATION.md) now records guarded P04/P05 routes, DTO and local automated verification. This earlier paragraph described the pre-implementation state. Flutter Calendar/Timezone UI remains unimplemented and D10 Settings is the proposed receiver.

**Approved contract:** The exact request/response DTO, Account authorization, ETag/error map, logical-day effect, UI dependency and acceptance tests are in the [combined Owner Decision Batch](PHASE_D9_COMPLETION_OWNER_DECISION_BATCH.md). The Backend route is now open only in the scoped local runtime; no Flutter UI is open. The table below is the historical design proposal where its field names differ from the approved DTO.

| Decision | Recommended minimal local contract | Reason and test gate |
| --- | --- | --- |
| P04 projection | Progress-owned read-only query of `learning_calendar` plus current `learning_day`, with Account guard. Return `currentZone`, nullable `pendingZone`, nullable `transitionStartedAt`, positive `calendarVersion`, strong `"calendar-N"` ETag, and current day ID/ordinal only if a day exists. No day creation on GET. | Gives P05 an authoritative version without device-time inference. Test two P04 reads leave row counts/versions unchanged, including no-day Account. |
| P05 mutation | Guarded `PUT /api/v1/me/learning-timezone`; body `{zone:<IANA>}`, `If-Match:"calendar-N"`; validate exact Account, expected version, one pending transition and 24-hour/old-day B1.7-R1 rule. Return the same `LearningCalendar` DTO/ETag as P04 after atomic update. | Prevents stale overwrites and aligns response with B6. Test invalid zone, same-zone no-op, pending conflict, concurrent version conflict, DST and next-day transitions. |
| Flutter UI | Keep P04/P05 unbound. Propose a minimal Settings entry and confirmation Dialog only after a separate Owner UI approval, with no device-local XP/Goal/Streak/logical-day calculation. | Current task explicitly forbids a new Calendar/Timezone screen. |

**Owner batch:** approve or amend (A) the P04 fields/behavior when no learning day exists; (B) P05 `If-Match` and response/ETag conventions; (C) a minimal UI entry/Dialog or continued UI deferral. After approval: implement Backend RED–GREEN plus OpenAPI/contract checker, run Backend regression, then integrate Flutter and visual/manual checks. Until then P04/P05 remain **Blocked**, and D9D cannot be called Integrated.
