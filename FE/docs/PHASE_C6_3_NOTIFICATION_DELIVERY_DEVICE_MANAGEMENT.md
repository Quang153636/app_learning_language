# C6.3 — Notification Delivery & Device Management

**Checked:** 2026-12-19. **Verdict:** Scoped Local Verified for the internal fixture harness; Conditional for runtime binding/delivery. C6.2 is Owner Accepted — Scoped Local Verified. N07/N07a/N08 HTTP, external Push/Email delivery and Manual Verification remain Blocked or Deferred by B3/B8. No FCM/APNs or external SMTP service was called.

## B6/B8 readiness

| Operation or seam | C6.3 result | Gate |
| --- | --- | --- |
| N07/N07a/N08 device binding | Internal `DeviceBindingService` and PostgreSQL persistence implement account/session/device identity, encrypted token, digest, versioned rotation/revoke and safe state without returning a usable token. Runtime service has no encryption key and rejects bind; no HTTP controller is registered. | B8 key management, protected device registration proof, abuse/retention policy and account-switch handoff remain open. Client OS permission is a hint, not proof. |
| Learning Push delivery | Internal `NotificationPushDeliveryWorker` consumes the C6.2 `NOTIFICATION_DELIVERY` durable intent in tests, creates one `notification_delivery` row per eligible binding, rechecks live source and sends only to `FixturePushDeliveryAdapter`. No runtime worker is registered. | Real transport, credential/key operations, provider response reconciliation, monitoring and mobile permission verification remain open. |
| Community | In-app only in the approved MVP. A queued Community row fails closed in the Push worker. | Community Rules, block/source recheck, grouping and retention remain blocked; no Community Push path is opened. |
| Email | Identity's existing `VerificationMail` port uses `localVerificationMail` restricted to a loopback Mailpit SMTP endpoint in development/test. C6.3 adds configuration tests; it does not alter OTP sending. | Initial OTP is still sent directly inside the registration transaction. Moving it to `durable_job` is blocked until encrypted/minimized OTP payload, send-time 600-second validity, retry/unknown outcome and cleanup are designed and tested. Mandatory security Email producer/delivery remains separate and blocked. |

## Implementation and invariants

Two C6.3 migrations add the B5 `device_push_binding` and `notification_delivery` tables. Binding uses a 32-byte injected local test key with domain-separated AES-256-GCM encryption and HMAC digest. Ciphertext is bound to Account, device ID and token version. Live device ID and token digest have partial unique PostgreSQL indexes. Revocation, confirmed invalid token and stale-session reconciliation erase usable ciphertext. A binding with the same device/token cannot be claimed by a second live Account; a revoked old session is ineligible immediately at delivery recheck and may be reconciled before a new Account binds. A client-only Account switch with no Backend logout or protected rebind cannot be detected: B8 must approve that handoff before N07 publication.

The fixture worker accepts **LEARNING** Inbox rows only. It checks Account status, a valid Backend session, Learning preference, exact active Environment/context, current logical day, current Goal/Due/Streak reasons and 21:00–08:00 quiet hours at fan-out and again before every attempt. It checks each binding's original session, OS permission report, invalidation and token version. The C6.2 Account Inbox item is not duplicated for multiple devices. `durable_job` records fan-out intent; `notification_delivery` records per-device attempts. Conditional PostgreSQL claims and leases protect concurrent workers. Known transient failure retries within the logical day with a three-attempt bound; known invalid token invalidates that binding. Unknown outcome or expired in-flight lease becomes `UNKNOWN` and is **not** retried automatically. A `SENT` row here means the fixture port accepted the request, not an external provider acknowledgement or exactly-once delivery.

No raw token, OTP, SMTP credential or sensitive provider payload is stored in `durable_job`, Inbox, fixture send records or logs. The encrypted binding is deliberately unavailable to runtime until B8 key management is approved. The fixture worker has no Nest startup timer and no HTTP route, so local automated verification cannot trigger Cloud Push.

## RED–GREEN and verification evidence

| Seam | RED | GREEN |
| --- | --- | --- |
| Protected binding | Integration failed because `device-binding.service` was absent. | PostgreSQL test proves encrypted storage, safe state, versioned rotation/revoke, conflict across live Accounts and revoked-session handoff. |
| Device fan-out | Integration failed because Push port/worker were absent. | One LEARNING Inbox item fans out to two fixture device deliveries; repeated tick and two concurrent fixture workers do not duplicate accepted sends. |
| Invalid recipient/source | Delivery interface initially had no tests for late invalidation. | Logout, stale Environment context, opt-out, quiet hours and erroneously queued Community rows produce no fixture Push. |
| Retry/unknown | Known token-invalid response initially left the binding eligible. | Token-invalid now clears the exact token version; known transient retries, rotated token cancels retry, unknown outcome stops without auto-retry. |
| Local Email | Mailpit configuration had no dedicated unit seam. | Loopback development/test endpoint is accepted; non-loopback and production configurations are rejected without sending mail. |

**Final automated checks:** Prisma validate, build and lint PASS; **66/66 unit, 125/125 PostgreSQL integration, 23/23 HTTP E2E PASS**. Integration and E2E ran sequentially. Dev/test PostgreSQL have **24 applied migrations** and no schema diff. N07/N07a/N08 are confirmed 404 by HTTP E2E. Gemini pilot remains `off`/`false`; CameraModule still uses fixture detection. Git index remained unchanged; no stage, commit or push occurred.

The older Camera integration 71/72 and HTTP E2E 22/23 observations remain evidence of an unresolved issue assigned to C7 Quality Gate. A passing C6.3 E2E run does not close them.

## Handoff to C6.4 and Owner gate

C6.4 needs B8 approval for encryption-key lifecycle, protected registration/account-switch proof, Push provider selection and credentials, real device permission behavior, delivery receipt/reconciliation, token and ciphertext retention/erasure, mandatory security Email handling and durable OTP design. N03–N06 HTTP/source visibility and Community notifications also require their own source/policy gates. Until then, keep runtime binding disabled, fixture Push worker unregistered and N07/N07a/N08 routes closed. Owner review ends C6.3; no C6.4 work is started here.
