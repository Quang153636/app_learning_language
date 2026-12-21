const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const root = path.resolve(__dirname, '../..');
const read = (relative) => fs.readFileSync(path.join(root, relative), 'utf8');
const profile = JSON.parse(read('FE/docs/PHASE_D10_LOCAL_OPENAPI_OVERLAY.json'));
const calendar = JSON.parse(read('FE/docs/PHASE_D9D_LOCAL_OPENAPI_OVERLAY.json'));
const controller = read('BE/be-db/src/modules/profile/profile.controller.ts');
const calendarController = read('BE/be-db/src/modules/progress/learning-calendar.controller.ts');

const operations = [
  ['M01', profile, '/api/v1/me/profile', 'get', controller, "@Controller('me/profile')"],
  ['M06', profile, '/api/v1/me/age-declarations', 'post', controller, "@Controller('me/age-declarations')"],
  ['P04', calendar, '/api/v1/me/learning-calendar', 'get', calendarController, "@Get('learning-calendar')"],
  ['P05', calendar, '/api/v1/me/learning-timezone', 'put', calendarController, "@Put('learning-timezone')"],
];
for (const [id, doc, route, method, source, marker] of operations) {
  const operation = doc.paths?.[route]?.[method];
  assert.equal(operation?.operationId, id, `${id}: OpenAPI method/path`);
  assert.deepEqual(operation?.security, [{ BackendSession: [] }], `${id}: opaque session`);
  assert.ok(source.includes(marker), `${id}: controller route`);
  assert.ok(operation.responses?.['200'], `${id}: response`);
  if (id === 'M06' || id === 'P05') {
    assert.ok(operation.parameters?.some((p) => p.name === 'If-Match' || p.$ref?.includes('IfMatch')),
      `${id}: If-Match`);
  }
}
const privateFields = profile.components.schemas.PrivateProfile.required;
for (const field of ['accountId', 'version', 'ageEligibility', 'communityEligible',
  'pendingNameRevision', 'environments']) {
  assert.ok(privateFields.includes(field), `M01: ${field}`);
}
assert.deepEqual(profile.components.schemas.AgeDeclaration.properties.communityEligible.enum, [false]);
console.log('D10 scoped local Profile/Calendar contract: 4/4 operations passed');
