# LINGOLENS Backend - C0 foundation and C1–C3 internal slices

This directory contains the provider-independent NestJS foundation. It has no login, learning, AI or notification endpoint. The only HTTP routes are `GET /api/v1/health/live` and `GET /api/v1/health/ready`.

## Local setup

Use Node.js 26 LTS, npm 11, Docker Desktop and Docker Compose. The lockfile was exercised with Node 26.13.0 locally; CG-B3-01 tested Node 26.15.0 in isolation. PostgreSQL is pinned to `18.7-alpine` in `compose.yaml`; Prisma CLI/Client/adapter are pinned to 7.10.1 and `pg` to 8.23.1.

1. Run `npm ci` in `BE/be-db/`.
2. Copy `.env.example` to `.env`, replace both example passwords with **distinct random local values**, and update all three database URLs to match. `.env` is ignored by Git. Keep the dev/test ports, usernames and database names shown; the test guard requires them. Do not paste real credentials into docs or chat.
3. Run `docker compose up -d --wait`. Compose binds PostgreSQL to `127.0.0.1:55432` (development) and `127.0.0.1:55433` (integration test). Each has its own persistent volume. Use `docker compose ps` to inspect health. `docker compose stop` stops these containers without deleting either volume.
4. Run `npm run db:generate`, `npm run db:migrate:dev`, then `npm run db:migrate:test`. The migrations create C0 `durable_job`, the limited C1 Account/Environment/Goal/Calendar/Receipt tables, the C2 Vocabulary Item/Collection/Membership tables, and C3 `learning_day`. Review every future migration before applying it; business tables arrive by slice.
5. Run `npm run build` and `npm run start:prod` or `npm run start:dev`. The Backend listens on `127.0.0.1:3000` by default. Check `http://127.0.0.1:3000/api/v1/health/live` and `/ready`.
6. Run `npm run lint`, `npm test -- --runInBand`, `npm run test:int`, and `npm run test:e2e -- --runInBand`.

`APP_ENV=development|test` is mandatory. Startup and Prisma migration configuration reject remote PostgreSQL targets and copied example credentials. The integration wrapper accepts only its dedicated local database, port and credential; it refuses a test target that matches development. No script resets or deletes databases or Docker volumes.

## Boundaries

`src/platform/config` validates local configuration. `src/platform/persistence` owns the Prisma technical client and transaction capability, not another module's business tables. `src/platform/http` owns validation, correlation IDs and RFC 9457-shaped safe errors. `src/platform/observability` owns safe logging. `src/platform/health` exposes liveness/readiness. The `durable_job` table is a storage foundation only; no job runner or notification delivery is implemented. C1 adds internal Identity access, Learning Environment, initial Progress Goal and the environment-lifecycle flow. C2 adds internal Vocabulary content validation/read and Library Collection/membership/browse; saved items are created only by test fixtures until Camera provenance and real Authentication exist. C3 adds an internal logical-day/Goal/timezone service plus pure Flashcard selection and Progress policies. No Study session or assessment is persisted; actor fixtures are limited to integration tests. There are no public C1–C3 business routes.

B3 Authentication, AI provider/privacy, full B5 schema, B6 107 operations and production infrastructure remain separate gates. See `FE/docs/PHASE_B_FINAL_QUALITY_GATE.md` from the workspace root.

The local C1 implementation, real-PostgreSQL checks, known limits and advisory triage are recorded in `FE/docs/PHASE_C1_ACCOUNT_ENVIRONMENT.md` from the workspace root. C0 and C1 are Owner Accepted as Local Verified. The owner accepted C2's limited local evidence in `FE/docs/PHASE_C2_VOCABULARY_LIBRARY.md`; C2 remains In Progress. C3's scoped evidence and blockers are in `FE/docs/PHASE_C3_STUDY_PROGRESS.md`.
