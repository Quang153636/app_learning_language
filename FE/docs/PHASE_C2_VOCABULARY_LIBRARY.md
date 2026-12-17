# Phase C2 — Vocabulary and Library provider-independent slice

**C3 dependency update (2026-12-17; pending owner review):** Protected L01 now projects current vocabulary state and `reviewDue` from real assessment/due data, including combined search, Collection filter and scoped cursor. Due reads sort by due ordinal and item ID. Existing local 5,000-row cap and production query/index proof remain open. V01–V10, L07, manual verification and C2 completion retain their prior gates; this new C3-dependent projection is not yet Owner Accepted.

**Owner disposition (2026-12-17):** Protected L01–L06 are **Scoped Owner Accepted (Local Verified)** on the 23/23 unit, 44/44 PostgreSQL integration and 11/11 HTTP E2E evidence. C2 remains **In Progress** and **Manual Verification Pending**. V01–V05, V06–V10, L07 and their dependencies remain open. The local 5,000-row safety cap is not a product limit; production query/index work remains required. The earlier “pending owner review” increment below is retained as dated implementation evidence.

**Protected C2 increment (2026-12-17; pending owner review):** The local Backend now exposes guarded L01 (saved Vocabulary browse/search, newest/oldest, scoped cursor, optional Collection), L02/L03 (Collection list/create), L04 (rename with version), L05 (atomic membership batch) and L06 (remove one membership). Account and Session come only from the real opaque-session Guard. Every operation checks live Account, original Session, active owned Environment and context version; mutations repeat these checks inside their transaction. Controllers use separate request DTOs, explicit safe response projections, and Library/Vocabulary application services under their owning modules. No production Vocabulary creation path or AI provenance was introduced. Collection list returns the complete bounded set (maximum 50) in the B6 page envelope with `nextCursor: null`.

**Local scope and limits:** L01 search matches saved term, Vietnamese meaning and reading through Unicode 17 folding, preserving tones; cursor HMAC key is domain-separated from the configured Auth key and remains stable across local processes using that configuration. The current scan is deliberately capped at 5,000 saved items per Environment (or 5,000 Collection memberships), returning `QUERY_TOO_BROAD` rather than silently omitting matches. The cap is a local safety boundary, **not** an approved MVP quantity limit. Indexed multilingual query/performance, credential and cursor-key rotation, and full D07/B8 production verification remain open. L01 status and `reviewDue` filters are rejected as `QUERY_INVALID` until C3 provides the accepted projection. V06 public detail remains open because audio availability is incomplete; V01–V05 remain blocked by C4 Camera provenance. V07/V08 and L07 remain blocked by Study invalidation and B8 retention. The owner has not yet accepted this protected C2 increment or manually tested it.

**Verification:** L02/L03 and the combined L01/L04–L06 HTTP behaviors each had a valid focused RED (404 missing route) and GREEN through registration → email OTP → login → real Guard. Test fixtures create saved items only inside PostgreSQL E2E setup; production has no manual save endpoint. Test-after checks cover cross-Account/Environment rejection, stale context, revoked session, scoped cursor rejection, duplicate membership and atomic invalid batch. Existing C2 PostgreSQL integration tests cover Unicode name equivalence, the 50 Collection limit, version conflicts and concurrent mutations. Full run: `npm run build`, `npm run lint`, `npm test -- --runInBand` 23/23, `npm run test:int` 44/44, `npm run test:e2e -- --runInBand` 11/11, `npx prisma validate`, and both dev/test migration deploys passed with 8 existing migrations and none pending. No schema or migration changed. The [C2 Thunder Client compatible collection](../../BE/be-db/manual-testing/lingolens-c2-protected.postman_collection.json) contains placeholders only; C2 manual verification is Pending.

**B6 operation overlay:** L01 is scoped (status/`reviewDue` pending); L02–L06 are protected local routes, with exact request/response shapes requiring final OpenAPI alignment before Flutter integration. V01–V05, V07–V10 and L07 remain blocked as above; V06 remains internal. C2 stays **In Progress**. The earlier “no public route” and process-local cursor statements below describe the 2026-12-15 baseline and are superseded only for this increment.

**Status (2026-12-15):** The owner accepted the scoped C2 implementation as **Local Verified** (10/10 unit, 22/22 real-PostgreSQL integration, 3/3 HTTP E2E). C2 remains **In Progress** for the dependent operations below; this is not full C2 completion. C1 is Completed — Owner Accepted (Local Verified). Phase B Final Conditional Pass, B3 Authentication deferral and B7 Free-tier Development Scope remain unchanged. No public C2 business route exists.

## Readiness and dependency boundary

The B4/B5/B6 chain for a saveable draft requires a real Camera request, selected detection candidate, origin session, exact context and duplicate review. C4 Camera and B3 Authentication do not yet supply these. Therefore C2 does **not** create `vocabulary_draft`, expose V01–V05, seed fake production provenance, call AI/TTS or save a word from arbitrary text. `vocabulary_item` exists only as the canonical saved-item target for Library relations and test-only fixtures. Its production write path is blocked until the source and session gates exist. Study/Progress history and B8 deletion retention also block material edit and deletion operations.

## Implemented scope

| Module/interface | Baseline | Local behavior | Limit |
| --- | --- | --- | --- |
| Vocabulary content validation | B1.4-03–05/07; B6 V05 | Required target term, Vietnamese meaning, target example and Vietnamese translation; script checks EN/ZH/JA/KO; EN IPA when supplied, ZH Pinyin required, JA Kana/KO aid when supplied; reading kind, grounded part of speech and audio/content version checks | Structural validation only; naturalness, semantic sense, exact Pinyin tone correctness and quality require AI/linguistic evaluation |
| Vocabulary read | B1.4-08/13; B6 V06 | Internal owner/active-context read, same-form duplicate-candidate lookup and safe Library snapshot; no automatic semantic decision or raw audio object key in Library projection | No public route or production create/save |
| Library Collection | B1.5-05–08; B6 L02–L04 | Create empty, rename with version, list live owned active-environment Collections; max 50/live Environment; exact live normalized-name uniqueness | L02 list currently returns at most 50, without B6 cursor page contract |
| Membership | B1.5-07/08; B6 L05/L06 | Atomic multi-Collection/item batch; one reference per pair; exact live same-Environment/owner checks; removal changes only membership, not word or Goal | Collection deletion and sourced Study invalidation wait for C3/B8 |
| Browse/search | B1.5-01–03/13; B6 L01 | Internal active-environment saved-item list, term/Vietnamese meaning/saved reading search, newest/oldest keyset pages, optional Collection filter, default 20/max 50, scope-bound HMAC cursor | No Progress status/`reviewDue` filter. Local query scans the scoped saved-item set in memory; process-local cursor key changes on restart. D07/B8 require production query/index and stable secret design before exposure. |

The C2 migration `20261215151546_c2_vocabulary_library` adds only `vocabulary_item`, `collection`, `collection_membership`. Follow-up migration `20261215160000_c2_audio_version_guard` fixes PostgreSQL three-valued CHECK behavior so an audio reference requires a matching non-null content version. It preserves exact Account/Environment identity with composite foreign keys; membership references the same Environment on both sides. Custom SQL adds live content/name checks, content/material/audio version checks and partial unique live Collection name keys. No draft, Study, Progress or media table was added.

## Unicode and search evidence

Collection display text is preserved after outer Unicode `White_Space` trim. The comparison key applies NFC → Unicode 17.0 default full case folding (C/F mappings) → NFC; accents and tones remain. The mapping is generated from the [Unicode 17 CaseFolding file](https://www.unicode.org/Public/17.0.0/ucd/CaseFolding.txt), SHA-256 `ff8d8fefbf123574205085d6714c36149eb946d717a0c585c27f0f4ef58c4183`; local Node 26.13.0 reports Unicode 17.0/ICU 78.3. Runtime rejects a different Unicode version rather than silently changing key semantics. Tests cover `Straße`/`STRASSE`, composed/decomposed Vietnamese, preserved tones, invisible/control rejection and 60 Unicode code points. Search tests cover Vietnamese tone preservation, ZH Pinyin, JA Kana and KO Hangul. This is local correctness evidence, not full D07 corpus, query performance or Unicode upgrade proof.

## B6 operation coverage

| Operation | C2 status |
| --- | --- |
| V01–V05 | Blocked: C4 Camera request/candidate, approved origin session B3, AI generation B7 and complete V05 duplicate decision/receipt |
| V06 | Internal safe read only; public auth route and audio availability pending |
| V07/V08 | Blocked: Progress/Study current-state and history effects plus B8-D04 deletion retention |
| V09/V10 | Blocked: B7 TTS/provider and media delivery gate |
| L01 | Internal list/search/Collection filter/newest-oldest/cursor verified locally; status/`reviewDue`, production query/index and stable cursor secret pending C3/D07/B8 |
| L02 | Internal owned list verified; B6 cursor response not yet implemented |
| L03/L04 | Internal create/rename verified; public routes wait B3 |
| L05/L06 | Internal atomic multi-pair add and membership removal verified; public routes wait B3 |
| L07 | Blocked: sourced Study invalidation and B8 deletion/retention policy |

## TDD and verification

| Behavior | RED observed | GREEN observed | Classification |
| --- | --- | --- | --- |
| Unicode Collection name policy | Focused `collection-name.spec.ts` failed on untrimmed/uncasefolded name and missing rejection | Same focused test passed after Unicode 17 policy | TDD Verified |
| Four-language content shape | Focused `vocabulary-content.spec.ts` failed on missing script/field/reading/audio errors | Same focused test passed after validator | TDD Verified |
| Collection create, rename, atomic membership add/remove, list, browse and cross-Collection batch | `library.int-spec.ts` failed at each deliberate `NOT_IMPLEMENTED` application interface | Each focused integration run passed after its implementation | TDD Verified |
| Limit/race, FK/partial unique, Pinyin/Kana/Hangul search | Added after corresponding implementation and passed | Real PostgreSQL integration | Test-after |
| Audio-version SQL guard | Focused test failed because PostgreSQL accepted an audio reference with null version | Corrective migration applied to both databases; same test passed | TDD Verified regression |
| Same-form duplicate candidates | Focused integration test failed with no candidates for two saved senses | Same test returned both items without merging or mutation | TDD Verified |

Final local verification: `npm run build`, `npm run lint`, `npm test -- --runInBand` **10/10**, `npm run test:int` **22/22** (12 C2, 8 C1, 2 C0) and `npm run test:e2e -- --runInBand` **3/3**. Both PostgreSQL development/test migration deployments and Prisma Client generation succeeded. No Flutter or real authenticated route was tested. `git diff --check` and separate untracked UTF-8/whitespace checks are recorded in the turn report.

## Security, Git and next gate

No dependency version changed, so the C1 npm advisory triage remains active; C2 added no public input path. In-memory search and process-local cursor signing must not be exposed as a production query contract until D07/B8 proof. Nested `BE/be-db/.git` still has no commits or remote; root Git still sees `BE/` as untracked. No repository structure was changed. C3 owns Progress state/due and Study coordination before Library status filters or item material edit/delete; C4 provides Camera request/candidate provenance before V01–V05. B3 Authentication must authorize any future public route. [C3 implementation status](PHASE_C3_STUDY_PROGRESS.md) supersedes this C2 handoff snapshot.
