# LINGOLENS Backend — local C0–C4.1 slices

This directory contains the NestJS foundation, a scoped Backend-owned Email/Password Authentication slice, guarded C1–C3 learning routes and the C4.1 Camera Backend foundation. C4.1 exposes local C01–C05 with synthetic fixture detection only; no Cloud AI call, real-user inference, Vocabulary draft/save, social sign-in, recovery, full deletion or notification delivery is complete. See `FE/docs/PHASE_C4_CAMERA_AI_FOUNDATION.md` and `FE/docs/PHASE_C_AUTHENTICATION_FOUNDATION.md` from the workspace root for exact coverage and limits.

## Local setup

Use Node.js 26 LTS, npm 11, Docker Desktop and Docker Compose. The lockfile was exercised with Node 26.13.0 locally; CG-B3-01 tested Node 26.15.0 in isolation. PostgreSQL is pinned to `18.7-alpine` in `compose.yaml`; Prisma CLI/Client/adapter are pinned to 7.10.1 and `pg` to 8.23.1.

1. Run `npm ci` in `BE/be-db/`.
2. Copy `.env.example` to `.env`, replace both example passwords with **distinct random local values**, and update all three database URLs to match. Add an independent 32-byte random `AUTH_HMAC_KEY` as 64 hex characters. Keep local-only Terms/Privacy version values and `AUTH_SMTP_HOST=127.0.0.1`, `AUTH_SMTP_PORT=1025`. `.env` is ignored by Git. Keep the dev/test ports, usernames and database names shown; the test guard requires them. Do not paste real credentials into docs or chat.
3. Run `docker compose up -d --wait`. Compose binds PostgreSQL to `127.0.0.1:55432` (development) and `127.0.0.1:55433` (integration test). Mailpit SMTP/UI bind only to `127.0.0.1:1025` and `127.0.0.1:8025`. Each PostgreSQL instance has its own persistent volume. Use `docker compose ps` to inspect health. `docker compose stop` stops containers without deleting either volume.
4. Run `npm run db:generate`, `npm run db:migrate:dev`, then `npm run db:migrate:test`. The migrations create C0 `durable_job`, scoped C1–C3/Auth tables and C4 Camera request/media/candidate tables. Review every future migration before applying it; the complete B5 catalog arrives by slice.
5. Run `npm run build` and `npm run start:prod` or `npm run start:dev`. The Backend listens on `127.0.0.1:3000` by default. Check `http://127.0.0.1:3000/api/v1/health/live` and `/ready`.
6. Run `npm run lint`, `npm test -- --runInBand`, `npm run test:int`, and `npm run test:e2e -- --runInBand`.

`APP_ENV=development|test` is mandatory. Startup and Prisma migration configuration reject remote PostgreSQL targets and copied example credentials. The integration wrapper accepts only its dedicated local database, port and credential; it refuses a test target that matches development. No script resets or deletes databases or Docker volumes.

## Boundaries

`src/platform/config` validates local configuration. `src/platform/persistence` owns the Prisma technical client and transaction capability, not another module's business tables. `src/platform/http` owns validation, correlation IDs and safe errors. `src/platform/observability` owns safe logging. `src/platform/health` exposes liveness/readiness. C1–C3 have scoped guarded business routes and real session checks; `src/modules/camera/` owns C4.1 temporary media, candidate selection and its durable detection worker. `src/modules/vocabulary/` owns the separate generation port but has no production generation/save route. The default Camera fixture adapter has no image mapping: arbitrary local uploads reach a truthful provider-unavailable state. Camera media is private under `.temp/camera-development` or `.temp/camera-test`, ignored by Git, and never served as a public URL. Test actor fixtures remain limited to integration tests.

B3 Authentication, AI provider/privacy, full B5 schema, B6 107 operations and production infrastructure remain separate gates. See `FE/docs/PHASE_B_FINAL_QUALITY_GATE.md` from the workspace root.

The local C1–C3 evidence and remaining gates are recorded in `FE/docs/PHASE_C1_ACCOUNT_ENVIRONMENT.md`, `PHASE_C2_VOCABULARY_LIBRARY.md` and `PHASE_C3_STUDY_PROGRESS.md`. C0/C1 are Owner Accepted; C2/C3 remain In Progress with scoped owner acceptance. C4.1 evidence is in `FE/docs/PHASE_C4_CAMERA_AI_FOUNDATION.md`; its manual collection is `manual-testing/lingolens-c4-camera.postman_collection.json`. C4.1 awaits owner review, and all manual verification remains Pending. B3/CG-C-AUTH-01 and B7/B8 external gates remain open.
