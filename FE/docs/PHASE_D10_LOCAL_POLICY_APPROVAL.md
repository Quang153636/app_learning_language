# D10 local policy approval and runtime record

**Owner decision, 2026-12-21:** The Owner approved the complete Terms and Privacy text in [the frozen D10 proposal](PHASE_D10_LOCAL_POLICY_PROPOSAL.md), with exact versions `local-test-terms-2026-12-21-v2` and `local-test-privacy-2026-12-21-v2`. The proposal file still carries its preapproval heading so the approved text is not silently rewritten. Its SHA-256 is `3E2D52848F09170BFF1D5CC7AF85BE235C71664E46F322FFFF1B7F3F71AA5029`; `node FE/scripts/generate-d10-local-policy.cjs --check` verifies that digest and the Dart display text. This approval is restricted to adult-operated, synthetic **local development/test**, not public policy publication or production M07.

## Differences from D9

| Topic | D9 local policy | Approved D10 local policy |
| --- | --- | --- |
| Account scope | One named disposable D9 Account and exact D9 deletion targets | Separate synthetic D10 registration Accounts for internal tests; no cross-Account deletion authority |
| Registration UI | Owner-run PowerShell registration and Mailpit | Flutter debug Register displays full texts and requires separate human Terms acceptance and Privacy acknowledgement before I01; Mailpit OTP remains local |
| Identity information | D9 test Account and its deletion purpose | New synthetic email/display name, transient password/OTP/flow secret, then local Login and Choose Language |
| HIBP | Backend free range check in I01 | Same fail-closed Backend check; D10 text explicitly describes the five-character SHA-1 prefix, HTTPS request and possible technical egress metadata |
| Production scope | Local only | Local only; no Cloud AI/TTS, paid service, public policy or automatic consent |

## Password autofill decision

The OS password manager may offer to save a password entered into an autofill group. Flutter's `AutofillGroup` defaults to committing its context when disposed, which can ask the platform to save values. The Owner approved `AutofillContextAction.cancel` for local debug Register and Login; these forms now request **no save on Flutter context disposal**. This does not disable a password manager chosen independently in device settings and is not a guarantee that the OS never surfaces its own suggestion. The app does not store the password, OTP or flow secret durably; D1 secure storage remains for the opaque session only. Clear any OS-saved test credential in device settings if the operator does not want it retained. Sources checked 2026-12-21: [Flutter AutofillGroup](https://api.flutter.dev/flutter/widgets/AutofillGroup/onDisposeAction.html), [AutofillContextAction](https://api.flutter.dev/flutter/widgets/AutofillContextAction.html), [TextInput.finishAutofillContext](https://api.flutter.dev/flutter/services/TextInput/finishAutofillContext.html).

## Activation limits

The ignored Backend local `.env` has the two approved v2 version IDs; only those two configuration lines were changed, without reading or printing secrets. Backend was restarted and health returned 200. Flutter shows the exact approved local text only in debug local API runtime; Preview remains independent. Backend rejects mismatched versions at I01/I05. No public version-read endpoint exists, so operator config inspection is the preflight check. Live registration, HIBP availability, OTP, session and Android navigation require Owner Manual Verification. See [D10 completion evidence](PHASE_D10_IDENTITY_PROFILE_SETTINGS_INTEGRATION.md).
