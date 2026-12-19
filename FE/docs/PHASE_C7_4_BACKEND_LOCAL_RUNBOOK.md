# C7.4 Backend local startup and verification runbook

**Owner acceptance, 2026-12-19:** The [Final Backend Quality Gate](PHASE_C7_4_FINAL_BACKEND_QUALITY_GATE.md) is **Conditional Pass for Scoped Phase D Local Integration**. This runbook may now support the approved 22 learning and eight B3-conditional Identity routes, using synthetic local data only. QG-01 remains monitored risk; reopen it on recurrence or real functional impact. B3 session/credential carrier approval is required before interactive Identity use. Phase D code has not begun in this documentation turn.

**C7.4A diagnosis checkpoint:** The [QG-01 follow-up](PHASE_C7_4A_QG01_TIMEOUT_DIAGNOSIS.md) records two green full regression cycles after test-only corrections, but the original Notification timeout cause remains unconfirmed. The gate was **Fail at that checkpoint**; the subsequent Owner acceptance above changed the limited local gate consequence.

**Checked:** 2026-12-19. This runbook describes the existing development/test runtime for synthetic data. The Owner-accepted conditional gate above authorizes only the selected local Phase D scope; these commands do not authorize production. The Backend accepts only `APP_ENV=development|test` and binds HTTP to `127.0.0.1` ([config](../../BE/be-db/src/platform/config/app-config.ts), [main](../../BE/be-db/src/main.ts)).

## Prerequisites and safe configuration

1. In `BE/be-db`, create or update the ignored `.env` from [.env.example](../../BE/be-db/.env.example). Set distinct local dev/test database passwords and URLs, a local HMAC key, accepted local Terms/Privacy versions and Mailpit host/port. Keep credentials in `.env`; do not paste values into tickets, logs, screenshots or Flutter source. `GEMINI_PILOT_MODE=off` and `GEMINI_PILOT_OWNER_APPROVED=false` remain required. CameraModule binds fixture detection in development/test. No Gemini key is needed for the 30 selected APIs.
2. Start Docker Desktop. The checked [Compose file](../../BE/be-db/compose.yaml) exposes dev PostgreSQL on loopback port **55432**, test PostgreSQL on **55433**, Mailpit SMTP **1025** and Mailpit UI **8025**. It uses separate persistent volumes; the runbook never deletes or resets them.
3. Use Node/npm compatible with the checked lockfile. Before a first install, review the [security findings](PHASE_C7_4_BLOCKER_REGISTER.md); do not run `npm audit fix` as part of startup.

```powershell
cd C:\Flutter-Project\app_learning_language\BE\be-db
docker compose --env-file .env up -d postgres-dev postgres-test mailpit
docker compose ps
npm ci
npm run db:generate
npm run db:migrate:dev
npm run db:migrate:test
npm run start:dev
```

Run migrations only against these isolated local databases. On an already prepared workspace, check migration status before applying anything:

```powershell
node scripts/with-db.cjs dev ./node_modules/prisma/build/index.js migrate status
node scripts/with-db.cjs test ./node_modules/prisma/build/index.js migrate status
```

`with-db.cjs` validates the exact loopback ports, database names and distinct credentials before setting `APP_ENV`/`DATABASE_URL`. A successful `GET http://127.0.0.1:3000/api/v1/health/live` confirms the process; `/api/v1/health/ready` checks PostgreSQL. The Mailpit UI is `http://127.0.0.1:8025`. Do not treat a health response as proof that an Identity, Camera or Cloud feature is ready.

## Device address for the selected local APIs

| Client | API base URL | Connection rule |
| --- | --- | --- |
| Backend host or desktop HTTP client | `http://127.0.0.1:3000/api/v1` | Local loopback only. |
| Standard Android Emulator | `http://10.0.2.2:3000/api/v1` | Android Emulator's `10.0.2.2` aliases the host loopback; verify on the actual emulator. [Android network address reference](https://developer.android.com/studio/run/emulator-networking-address). |
| Physical Android test device with ADB | `http://127.0.0.1:3000/api/v1` on the device **after** `adb -s <serial> reverse tcp:3000 tcp:3000` | Bind the reverse tunnel to the explicit device serial and remove it after the session. [Android ADB reverse reference](https://developer.android.com/develop/ui/views/layout/webapps/access-local-server). |

The server does not listen on a LAN interface. A physical device on Wi-Fi alone cannot use the host's LAN IP with this configuration. Plain HTTP is a controlled debug/local transport; B3/B8 secure client storage and production transport remain separate gates. Verify Android cleartext debug policy during Phase D; this runbook does not change Flutter configuration.

## Selected API use and regression commands

The [C7.2 handoff](PHASE_C7_2_LOCAL_API_HANDOFF.md) lists exactly **22 learning** and **8 conditional Identity bootstrap** operations with headers, request/response examples and error actions. The [OpenAPI 3.0.3 artifact](PHASE_C7_3_LOCAL_OPENAPI.json) is scoped to those 30. Use `Authorization: Bearer <Backend opaque session>` where specified, propagate the exact active Environment/context version, use a fresh `Idempotency-Key` for a new intent and a server-issued strong `If-Match` for versioned writes. Clear private client state after 401; re-read and resolve 409/412 rather than silently replaying a stale mutation. Never use the extra Study resume helper or a gated route as a shortcut.

```powershell
npm run contract:local
node scripts/generate-local-openapi.cjs
npx prisma validate
node scripts/with-db.cjs dev ./node_modules/prisma/build/index.js migrate diff --from-config-datasource --to-schema prisma/schema.prisma --exit-code
node scripts/with-db.cjs test ./node_modules/prisma/build/index.js migrate diff --from-config-datasource --to-schema prisma/schema.prisma --exit-code
npm run build
npm run lint
npm test -- --runInBand
npm run test:int
npm run test:e2e -- --runInBand
```

Run integration and E2E **sequentially** against the test database. At C7.4, isolated Notification Preferences passed but full integration had two different 5-second timeout failures; full E2E and isolated V01–V05 also timed out. See the [Quality Gate](PHASE_C7_4_FINAL_BACKEND_QUALITY_GATE.md) before interpreting a later green run. Retain all failure evidence. Do not delete volumes or development data to force a passing result.
