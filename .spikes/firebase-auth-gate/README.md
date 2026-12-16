# Firebase Authentication local gate harness — THROWAWAY

Question: Can Firebase client SDK and Auth REST mutate a password outside a LINGOLENS Backend flow? This harness uses a `demo-` Authentication Emulator project and synthetic `example.invalid` email. It proves only that the local SDK/Admin/REST paths run; it cannot prove production policy, automatic linking, blocking-function order, OAuth, Apple token revocation, quota or billing behavior.

Run from this directory with Node.js, Java and Firebase CLI installed:

```powershell
npm ci
npm run check:local
```

The script uses emulator host `127.0.0.1:9099`, checks client sign-up, Admin SDK token verification, direct client SDK password update and direct Auth REST password update, then deletes its synthetic user. It does not print passwords, ID tokens or credentials. The `demo-` project ID is local and must not be replaced with a real Firebase project for this command. Dependency versions and exact results are recorded in the B3 managed-auth research note.

Keep this isolated artifact out of the Flutter and `BE/be-db/` product source. It is not a production authentication design or a B1.1 compliance test.

## Cloud F02 subset — shared Spark development project

The owner approved `app-learning-language` for both Development and the Authentication Compatibility Gate. Copy `.env.local.example` to the ignored `.env.local` and fill the configuration of a **Web app in this exact project** locally. The script requires the exact project ID, matching auth domain, explicit scope confirmation, a read-only API-key/Web-app project match and a read-only Password Policy match. The public config endpoint does not expose Email/Password enablement; the owner must confirm that in Console. It refuses an emulator or any other project. Before running, record the current Authentication providers, password policy, account-linking mode and existing Users count in Firebase Console; use only harness-generated `lingolens-gate-…@example.invalid` identities. Run `npm run check:cloud:f02` only after these conditions are met. The script checks password length/Unicode/space/common candidates and direct SDK/REST mutations, then attempts to delete only users it created in that run. A `manual_required` cleanup result names only its own test user for manual review. Verify cleanup and restore the recorded Authentication configuration after testing. Recovery email, a verified breached-password fixture, Google/Apple and linking need separate cases.

The first Cloud F02 subset ran on 2026-12-13: six cases passed and two failed B1.1 password requirements (eight Unicode-code-point emoji password and a common password were accepted). The owner verified zero Users and unchanged settings afterward. P1 is a blocking fit gap for the tested Spark configuration; further Cloud cases are paused for owner review. See `FE/docs/PHASE_B3_MANAGED_AUTH_RESEARCH.md` for the redacted case table. The first harness run exited 0 despite individual Fail results; the script now sets a nonzero exit code for Fail, Blocked or manual cleanup. Do not rerun it solely to observe the new exit code.
