// THROWAWAY LOCAL HARNESS. Uses only a demo- Firebase Authentication emulator.
// It checks SDK/Admin/REST paths, not Firebase production policy or B1.1 fit.
import assert from 'node:assert/strict';
import { randomUUID } from 'node:crypto';
import { initializeApp as initializeClient, deleteApp } from 'firebase/app';
import {
  getAuth,
  connectAuthEmulator,
  createUserWithEmailAndPassword,
  signInWithEmailAndPassword,
  signOut,
  updatePassword,
} from 'firebase/auth';
import { initializeApp as initializeAdmin, deleteApp as deleteAdminApp } from 'firebase-admin/app';
import { getAuth as getAdminAuth } from 'firebase-admin/auth';

const projectId = 'demo-lingolens-auth-gate';
const apiKey = 'demo-local-only';
const email = `gate-${randomUUID()}@example.invalid`;
const clientApp = initializeClient({ projectId, apiKey }, `client-${randomUUID()}`);
const clientAuth = getAuth(clientApp);
connectAuthEmulator(clientAuth, 'http://127.0.0.1:9099', { disableWarnings: true });
const adminApp = initializeAdmin({ projectId }, `admin-${randomUUID()}`);
const adminAuth = getAdminAuth(adminApp);
const observations = [];
let uid;

try {
  const created = await createUserWithEmailAndPassword(clientAuth, email, 'ApprovedStartPassword_20');
  uid = created.user.uid;
  const decoded = await adminAuth.verifyIdToken(await created.user.getIdToken());
  assert.equal(decoded.uid, uid);
  assert.equal(decoded.aud, projectId);
  observations.push('Client create + Admin verifyIdToken in emulator: PASS');

  // B1.1 requires 15 code points. A modified client can call this SDK path
  // without entering the LINGOLENS Backend policy flow.
  await updatePassword(created.user, 'short123');
  await signOut(clientAuth);
  const sdkChanged = await signInWithEmailAndPassword(clientAuth, email, 'short123');
  assert.equal(sdkChanged.user.uid, uid);
  observations.push('Direct client SDK password mutation to 8 characters: ACCEPTED IN EMULATOR');

  const response = await fetch(
    `http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:update?key=${apiKey}`,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ idToken: await sdkChanged.user.getIdToken(), password: 'tiny4567', returnSecureToken: true }),
    },
  );
  assert.equal(response.status, 200, 'emulator REST password update should succeed');
  const result = await response.json();
  assert.equal(result.localId, uid);
  await signOut(clientAuth);
  const restChanged = await signInWithEmailAndPassword(clientAuth, email, 'tiny4567');
  assert.equal(restChanged.user.uid, uid);
  observations.push('Direct Auth REST password mutation to 8 characters: ACCEPTED IN EMULATOR');
} finally {
  if (uid) await adminAuth.deleteUser(uid);
  await deleteApp(clientApp);
  await deleteAdminApp(adminApp);
}

for (const observation of observations) process.stdout.write(`${observation}\n`);
process.stdout.write('Scope: demo Auth emulator only; no real Firebase project, OAuth, billing, blocking function or production policy tested.\n');
