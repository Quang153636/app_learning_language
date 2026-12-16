// THROWAWAY CLOUD HARNESS: mutates only owned test users in the owner-approved development project.
// No Admin credential or LINGOLENS product source is used. Do not log tokens or passwords.
import { randomUUID } from 'node:crypto';
import { initializeApp, deleteApp } from 'firebase/app';
import {
  getAuth,
  createUserWithEmailAndPassword,
  signInWithEmailAndPassword,
  signOut,
  updatePassword,
  deleteUser,
} from 'firebase/auth';

const projectId = process.env.FIREBASE_TEST_PROJECT_ID;
const apiKey = process.env.FIREBASE_TEST_API_KEY;
const appId = process.env.FIREBASE_TEST_APP_ID;
const authDomain = process.env.FIREBASE_TEST_AUTH_DOMAIN;
if (
  process.env.CONFIRM_SHARED_DEV_AUTH_TEST !== 'app-learning-language/CLOUD_F02/TEST_USERS_ONLY' ||
  projectId !== 'app-learning-language' ||
  !apiKey || apiKey.includes('REPLACE') ||
  !appId || appId.includes('REPLACE') ||
  authDomain !== `${projectId}.firebaseapp.com` ||
  process.env.FIREBASE_AUTH_EMULATOR_HOST
) {
  throw new Error('Refusing Cloud run: confirm the exact shared development project and F02 scope in .env.local.');
}

// An API key can target another project even when the local projectId looks correct.
// Stop before any account mutation unless Firebase resolves this key to the approved project.
const configResponse = await fetch(`https://identitytoolkit.googleapis.com/v1/projects?key=${encodeURIComponent(apiKey)}&firebaseAppId=${encodeURIComponent(appId)}`);
if (!configResponse.ok) throw new Error(`Refusing Cloud run: project preflight failed (HTTP ${configResponse.status}).`);
const projectConfig = await configResponse.json();
const appProjectNumber = /^1:(\d+):web:/.exec(appId)?.[1];
if (!appProjectNumber || projectConfig.projectId !== appProjectNumber ||
    !projectConfig.authorizedDomains?.includes(authDomain)) {
  throw new Error('Refusing Cloud run: API key or Web app does not match the approved project.');
}
const policyResponse = await fetch(`https://identitytoolkit.googleapis.com/v2/passwordPolicy?key=${encodeURIComponent(apiKey)}`);
if (!policyResponse.ok) throw new Error(`Refusing Cloud run: password-policy preflight failed (HTTP ${policyResponse.status}).`);
const policy = await policyResponse.json();
const strength = policy.customStrengthOptions ?? {};
if (policy.enforcementState !== 'ENFORCE' || strength.minPasswordLength !== 15 || strength.maxPasswordLength !== 4096 ||
    strength.containsLowercaseCharacter || strength.containsUppercaseCharacter ||
    strength.containsNumericCharacter || strength.containsNonAlphanumericCharacter) {
  throw new Error('Refusing Cloud run: password policy does not match the recorded F02 baseline.');
}

const app = initializeApp({ projectId, apiKey, appId, authDomain }, `cloud-f02-${randomUUID()}`);
const auth = getAuth(app);
const results = [];
const email = () => `lingolens-gate-${randomUUID()}@example.invalid`;
const ownedUsers = new Map();

function rememberOwned(user, address) {
  if (user.email !== address || !address.startsWith('lingolens-gate-') || !address.endsWith('@example.invalid')) {
    throw new Error('Refusing test account with unexpected identity.');
  }
  ownedUsers.set(user.uid, address);
}

async function removeOwned(user) {
  if (!user || !ownedUsers.has(user.uid)) return;
  const address = ownedUsers.get(user.uid);
  if (user.email !== address || auth.currentUser?.uid !== user.uid) {
    results.push({ cleanup: 'manual_required', uid: user.uid, email: address });
    return;
  }
  try {
    await deleteUser(user);
    ownedUsers.delete(user.uid);
  } catch (error) {
    results.push({ cleanup: 'manual_required', uid: user.uid, email: address, errorCode: error.code ?? error.name });
  }
}

async function createCase(id, candidate, expected) {
  let user;
  let actual;
  let errorCode;
  const address = email();
  try {
    user = (await createUserWithEmailAndPassword(auth, address, candidate)).user;
    rememberOwned(user, address);
    actual = 'accepted';
  } catch (error) {
    errorCode = error.code ?? error.name;
    actual = errorCode === 'auth/weak-password' || errorCode === 'auth/password-does-not-meet-requirements'
      ? 'rejected'
      : 'inconclusive';
  } finally {
    await removeOwned(user);
    await signOut(auth);
  }
  results.push({ id, expected, actual, errorCode, verdict: actual === 'inconclusive' ? 'Blocked' : actual === expected ? 'Pass' : 'Fail' });
}

async function mutationCase(id, channel) {
  const address = email();
  const approved = 'ApprovedStartPassword_20';
  const invalid = 'short123';
  let user;
  let actual;
  let errorCode;
  try {
    user = (await createUserWithEmailAndPassword(auth, address, approved)).user;
    rememberOwned(user, address);
    if (channel === 'sdk') {
      try {
        await updatePassword(user, invalid);
        actual = 'accepted';
      } catch (error) {
        errorCode = error.code ?? error.name;
        actual = errorCode === 'auth/weak-password' || errorCode === 'auth/password-does-not-meet-requirements'
          ? 'rejected'
          : 'inconclusive';
      }
    } else {
      const response = await fetch(`https://identitytoolkit.googleapis.com/v1/accounts:update?key=${encodeURIComponent(apiKey)}`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ idToken: await user.getIdToken(), password: invalid, returnSecureToken: true }),
      });
      actual = response.ok ? 'accepted' : 'inconclusive';
      if (!response.ok) {
        const body = await response.json();
        errorCode = body?.error?.message ?? `HTTP_${response.status}`;
        if (String(errorCode).startsWith('WEAK_PASSWORD') || String(errorCode).startsWith('PASSWORD_DOES_NOT_MEET_REQUIREMENTS')) {
          actual = 'rejected';
        }
      }
    }
    if (actual === 'inconclusive') {
      results.push({ id, expected: 'rejected', actual, errorCode, verdict: 'Blocked' });
      return;
    }
    await signOut(auth);
    const current = actual === 'accepted' ? invalid : approved;
    user = (await signInWithEmailAndPassword(auth, address, current)).user;
    results.push({ id, expected: 'rejected', actual, errorCode, credentialStateVerified: true, verdict: actual === 'rejected' ? 'Pass' : 'Fail' });
  } catch (error) {
    results.push({ id, expected: 'rejected', actual: 'inconclusive', errorCode: error.code ?? error.name, verdict: 'Blocked' });
  } finally {
    await removeOwned(user);
    await signOut(auth);
  }
}

try {
  await createCase('P1-14-ASCII', 'FourteenChars1', 'rejected');
  await createCase('P1-15-ASCII', 'FifteenChars123', 'accepted');
  await createCase('P1-8-EMOJI', '😀'.repeat(8), 'rejected'); // Eight Unicode code points, 16 UTF-16 code units.
  await createCase('P1-64-UNICODE', '界'.repeat(64), 'accepted');
  await createCase('P1-SPACES', '  spaced pass 15  ', 'accepted');
  await createCase('P1-COMMON', 'passwordpassword', 'rejected');
  await mutationCase('P1-SDK-DIRECT', 'sdk');
  await mutationCase('P1-REST-DIRECT', 'rest');
} finally {
  await deleteApp(app);
}

process.stdout.write(`${JSON.stringify({ projectId, scope: 'Cloud Spark F02 subset only; reset, known-breached corpus, linking and Apple not tested', results }, null, 2)}\n`);
if (results.some((result) => result.verdict === 'Fail' || result.verdict === 'Blocked' || result.cleanup === 'manual_required')) {
  process.exitCode = 1;
}
