# C7.4A — QG-01 Timeout Diagnosis & Remediation

**Subsequent Owner decision, 2026-12-19:** The [Final Backend Quality Gate](PHASE_C7_4_FINAL_BACKEND_QUALITY_GATE.md) is now **Conditional Pass — Owner Accepted for Scoped Phase D Local Integration**. The Owner accepted the unexplained Notification Preferences timeout as a local-only monitored risk; QG-01 is not fully fixed. The Fail verdict and all observations below describe the C7.4A diagnosis checkpoint and remain intact.

**Checked:** 2026-12-19. **Verdict: FAIL at the Final Backend Quality Gate.** Two complete post-fix integration/E2E cycles passed, but the original Notification Preferences full-suite timeout has no confirmed cause. The Owner's C7.4A rule requires a Fail when a cause remains unidentified. This is a narrower uncertainty than the original C7.4 result; the historical failures remain recorded in [C7.4](PHASE_C7_4_FINAL_BACKEND_QUALITY_GATE.md). C7.3 remains Owner Accepted — Scoped Local Verified. Phase D has not begun.

## Reproduction and measured boundary

| Observation | Evidence | Conclusion |
| --- | --- | --- |
| Original C7.4 integration run 1 | 149/150 test bodies; Notification Preferences `keeps optional preferences off by default` exceeded Jest's existing 5-second test limit. | Failure confirmed, cause unconfirmed. |
| Original C7.4 integration run 2 | 150/150 test bodies, Library `afterAll` exceeded the existing 5-second hook limit. | Failure confirmed. |
| Original C7.4 E2E and C7.4A focused RED | 25/26 full E2E and the isolated V01–V05 scenario exceeded the existing 5-second test limit. | Reproducible cumulative test-budget defect. |
| Focused Notification timing | 1/1 PASS; account setup 208 ms, first read 316 ms, first update 355 ms, foreign read 424 ms, version conflict 507 ms, final update/read 556 ms cumulative. | No intrinsic 5-second operation found in isolation. The original full-suite cause remains a hypothesis. |
| Focused V01–V05 timing before fix | Session 951 ms; Environment 1,102; capture 1,291; Camera worker 1,478; Vocabulary worker 2,075; draft audio 2,466; save 2,666; Library detail 3,066; item audio 3,461; assessment/Progress 4,158; edit/history 5,025 ms, with deletion and context switch still to run. | Many valid HTTP/worker steps cumulatively crossed the test budget; no one request was the 5-second outlier. |
| Library teardown before fix | 18 synthetic test Accounts, 14 ordered delete operations per Account (about 252 statements/commits); isolated `afterAll` 2,758 ms, individual Accounts 39–407 ms. | Per-Account transaction/round-trip count left too little hook headroom when local I/O varied. The original 5-second run cannot be attributed to one query from the available logs. |

Temporary `[DEBUG-QG01]` timing marks were removed after diagnosis. No timeout, sleep, automatic retry, skip, assertion reduction, PostgreSQL setting or volume was changed.

## Minimal changes and RED–GREEN

- Split the original single V01–V05 HTTP E2E scenario into three sequential public-interface tests: Camera candidate through atomic Library save; audio/Flashcard/Progress and content edit; deletion/redaction and stale Environment context. The original assertions and fixture cleanup remain; C7.3 response-contract assertions remain. Focused **RED 1/1 timeout → GREEN 3/3**, then full E2E **28/28 twice**.
- Batch the Library integration fixture cleanup for its 18 owned Account IDs into one Prisma transaction with the same FK-safe delete order and `IN` ownership filters. Isolated teardown fell from **2,758 ms to 162 ms**, of which the transaction was **136 ms**. Library file **15/15 PASS**, then full integration **150/150 twice**. This is test fixture cleanup only; application deletion behavior is unchanged.
- The Notification Preferences test was inspected and timed without a product-code change. Its original timeout is **not** labeled fixed or explained by the Library improvement. A recurrence needs per-stage timing during a failing full run plus simultaneous PostgreSQL wait/connection and host I/O samples.

## PostgreSQL, Docker and lifecycle diagnostics

Read-only local checks after the passing runs found dev/test PostgreSQL healthy on 55432/55433 and Mailpit healthy. The test database had one active diagnostic connection, zero waiting locks, zero idle-in-transaction sessions and `max_connections=100`; no Node test process remained after Jest exited. Docker's test PostgreSQL used about 50 MiB of a 3.673 GiB limit and about 0.01% CPU at rest. Cumulative block I/O was 304 MB read / 1.46 GB write. This does not show pool saturation or memory exhaustion at rest and does not exclude a transient wait during a test.

The original C7.4 full run observed one PostgreSQL `WalSync` wait. A third full integration run with read-only `pg_stat_activity` samples every roughly 0.5 seconds also passed 150/150, despite brief `WalSync`, `WALWrite` and `transactionid` lock waits and intermittent `idle in transaction` states. Sampling was not correlated to a failed test body; the run took 135.561 seconds versus 35.081 seconds for the unsampled prior cycle, so the instrumentation itself may have affected timing. Docker showed about 7% test-PostgreSQL CPU and 51 MiB memory during this run, without a memory ceiling. After the earlier full runs, `pg_stat_checkpointer` reported 116 timed and one requested checkpoint, with 1,369,352 ms cumulative write time and 8,865 ms cumulative sync time; `pg_stat_wal.wal_bytes` was 137,714,583 since its statistics reset. These cumulative counters cannot locate the past timeout. WAL I/O timing is disabled in the current server configuration; it was not enabled for this task. No lock wait was observed at rest. A direct connection-pool ceiling was not observed.

Camera, Vocabulary, Notification, retention and deletion workers use timers with module-destroy cleanup; the reviewed timers are unref'd. Notification Digest/Scheduler also launch an initial asynchronous cycle. Nest E2E calls `app.close()` and Prisma disconnects on module destroy. No surviving Node process or connection was found after test exit. An in-flight worker cycle during teardown remains an unconfirmed hypothesis; do not convert it into a root-cause claim.

## Final verification

All integration and E2E runs below were sequential; the second cycle ran after removal of temporary timing marks.

| Check | Result |
| --- | --- |
| Focused Notification | 1/1 PASS, 556 ms measured through final operation |
| Focused Library | 15/15 PASS; batched hook 162 ms |
| Focused split cross-module E2E | 3/3 PASS |
| Full PostgreSQL integration cycle 1 / cycle 2 | 150/150, 17/17 suites, 60.815 s / 35.081 s |
| Full PostgreSQL integration with read-only PG wait sampling | 150/150, 17/17 suites, 135.561 s; brief WAL and lock waits, no timeout |
| Full HTTP E2E cycle 1 / cycle 2 | 28/28, 2/2 suites, 18.876 s / 18.312 s |
| Prisma validate | PASS |
| Dev/test migration status | PASS; 31 applied migrations each, current |
| Dev/test schema diff | PASS; no difference |
| Build / lint | PASS / PASS |
| Unit | 67/67, 24/24 suites PASS |
| Selected OpenAPI generation / local contract checker | 30 operations current / 30/30 PASS |

**QG-01 remaining gate:** reproduce or otherwise identify the full-suite Notification timeout with sufficient simultaneous timing and database/host evidence, then run the same full regression without a timeout recurrence. Per-query and per-worker timings during that failed run are unavailable; the stage timing above does not identify an individual slow SQL statement. The two complete green cycles and one sampled green integration run materially reduce risk but do not satisfy the Owner's explicit cause-identification rule. Preserve the 22 local learning API + eight B3-conditional Identity bootstrap handoff only as a prepared plan. The other 24 HTTP routes, 27 internal interfaces and 26 absent operations are unchanged; no operation is Production Verified. The 27 dependency findings including five High, B3/B8, historical Camera failures, real AI/delivery, deletion production and Manual Verification remain open. No Cloud call, Flutter change, Git index change or database deletion occurred.
