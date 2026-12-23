const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const root = path.resolve(__dirname, '../..');
const read = (name) => fs.readFileSync(path.join(root, name), 'utf8');
const spec = JSON.parse(read('FE/docs/PHASE_D12_LOCAL_OPENAPI_OVERLAY.json'));
const b6 = read('FE/docs/PHASE_B6_API_CONTRACTS.md');
const backend = read('BE/be-db/src/modules/notifications/notification-preference.controller.ts');
const dto = read('BE/be-db/src/modules/notifications/notification-http.dto.ts');
const client = read('FE/lib/features/notifications/data/notification_preferences_remote_repository.dart');

assert.equal(spec.openapi, '3.0.3');
assert.deepEqual(Object.keys(spec.paths), ['/api/v1/me/notification-preferences']);
const operations = Object.entries(spec.paths['/api/v1/me/notification-preferences']);
assert.deepEqual(operations.map(([method, op]) => [method, op.operationId]),
  [['get', 'N01'], ['patch', 'N02']]);
for (const [method, operation] of operations) {
  assert.ok(operation.security?.some((entry) => 'BackendSession' in entry));
  assert.ok(operation.responses['200']?.headers?.ETag);
  assert.ok(operation.responses['200']?.content?.['application/json']?.schema?.$ref);
  assert.ok(operation.responses.default?.content?.['application/problem+json']?.schema?.$ref);
  assert.match(b6, new RegExp(`\\| ${operation.operationId} \\x60${method.toUpperCase()} \/api\/v1\/me\/notification-preferences\\x60`));
}
assert.equal(operations[1][1].parameters[0].name, 'If-Match');
assert.equal(operations[1][1].parameters[0].required, true);
assert.ok(operations[1][1].requestBody.content['application/json']);
assert.deepEqual(spec.components.schemas.NotificationPreferencePatch.properties,
  { learningEnabled: { type: 'boolean' }, communityEnabled: { type: 'boolean' } });
assert.match(backend, /@Controller\('me\/notification-preferences'\)/);
assert.match(backend, /@UseGuards\(AuthSessionGuard\)/);
assert.match(backend, /@Get\(\)/);
assert.match(backend, /@Patch\(\)/);
assert.match(backend, /setHeader\('ETag'/);
assert.match(dto, /learningEnabled\?: boolean/);
assert.match(dto, /communityEnabled\?: boolean/);
assert.doesNotMatch(dto, /securityEnabled/);
assert.match(client, /path: '\/me\/notification-preferences'/);
assert.match(client, /requiresSession: true/);
assert.match(client, /ifMatch: '"notification-preferences-\$expectedVersion"'/);
process.stdout.write('D12 local contract: N01/N02 2/2 route, session, DTO, ETag, If-Match and Flutter adapter\n');
