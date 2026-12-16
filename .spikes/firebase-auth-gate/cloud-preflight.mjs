// Read-only preflight for the owner-approved shared Spark development project.
// Never print the API key, app ID, auth tokens or raw Firebase response bodies.
const projectId = process.env.FIREBASE_TEST_PROJECT_ID;
const apiKey = process.env.FIREBASE_TEST_API_KEY;
const appId = process.env.FIREBASE_TEST_APP_ID;
const authDomain = process.env.FIREBASE_TEST_AUTH_DOMAIN;
if (
  projectId !== 'app-learning-language' ||
  authDomain !== 'app-learning-language.firebaseapp.com' ||
  !apiKey || apiKey.includes('REPLACE') ||
  !appId || appId.includes('REPLACE') ||
  process.env.CONFIRM_SHARED_DEV_AUTH_TEST !== 'app-learning-language/CLOUD_F02/TEST_USERS_ONLY' ||
  process.env.FIREBASE_AUTH_EMULATOR_HOST
) throw new Error('Preflight refused: local project and scope guard failed.');

const configResponse = await fetch(`https://identitytoolkit.googleapis.com/v1/projects?key=${encodeURIComponent(apiKey)}&firebaseAppId=${encodeURIComponent(appId)}`);
const config = configResponse.ok ? await configResponse.json() : {};
const policyResponse = await fetch(`https://identitytoolkit.googleapis.com/v2/passwordPolicy?key=${encodeURIComponent(apiKey)}`);
const policy = policyResponse.ok ? await policyResponse.json() : {};
const strength = policy.customStrengthOptions ?? {};
const appProjectNumber = /^1:(\d+):web:/.exec(appId)?.[1];
const appAndKeyMatch = Boolean(configResponse.ok && appProjectNumber && config.projectId === appProjectNumber &&
  Array.isArray(config.authorizedDomains) && config.authorizedDomains.includes(authDomain));
const policyMatchesF02 = policyResponse.ok && policy.enforcementState === 'ENFORCE' &&
  strength.minPasswordLength === 15 && strength.maxPasswordLength === 4096 &&
  !strength.containsLowercaseCharacter && !strength.containsUppercaseCharacter &&
  !strength.containsNumericCharacter && !strength.containsNonAlphanumericCharacter;
process.stdout.write(`${JSON.stringify({
  projectHttp: configResponse.status,
  appAndKeyMatch,
  policyHttp: policyResponse.status,
  policyMatchesF02,
  policy: policyResponse.ok ? {
    enforcement: policy.enforcementState ?? null,
    min: strength.minPasswordLength ?? null,
    max: strength.maxPasswordLength ?? null,
    lowercase: strength.containsLowercaseCharacter ?? false,
    uppercase: strength.containsUppercaseCharacter ?? false,
    numeric: strength.containsNumericCharacter ?? false,
    symbol: strength.containsNonAlphanumericCharacter ?? false,
    forceUpgradeOnSignin: policy.forceUpgradeOnSignin ?? false,
  } : null,
}, null, 2)}\n`);
if (!appAndKeyMatch || !policyMatchesF02) process.exitCode = 1;
