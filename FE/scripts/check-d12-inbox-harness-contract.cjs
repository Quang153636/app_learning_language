const assert = require('node:assert/strict');
const { readFileSync } = require('node:fs');
const { resolve } = require('node:path');

const root = resolve(__dirname, '../..');
const read = (path) => readFileSync(resolve(root, path), 'utf8');
const spec = JSON.parse(read('FE/docs/PHASE_D12_N03_N06_HARNESS_OPENAPI.json'));
const b6 = read('FE/docs/PHASE_B6_API_CONTRACTS.md');
const controller = read('BE/be-db/src/modules/notifications/security-inbox.controller.ts');
const e2e = read('BE/be-db/test/notification-http.e2e-spec.ts');
const appModule = read('BE/be-db/src/app.module.ts');
const notificationModule = read('BE/be-db/src/modules/notifications/notification.module.ts');
assert.equal(spec['x-status'], 'TEST_HARNESS_ONLY_DO_NOT_CALL_FROM_FLUTTER');
assert.match(controller, /@Controller\('me\/notifications'\)/);
assert.match(controller, /@UseGuards\(AuthSessionGuard\)/);
assert.match(e2e, /controllers: \[D12NotificationController\]/);
assert.doesNotMatch(appModule, /D12NotificationController/);
assert.doesNotMatch(notificationModule, /D12NotificationController/);

const operations = [
  ['N03', 'get', '/api/v1/me/notifications', /@Get\(\)\s+async list/],
  ['N04', 'get', '/api/v1/me/notifications/unread-count', /@Get\('unread-count'\)\s+async unreadCount/],
  ['N05', 'put', '/api/v1/me/notifications/{notificationId}/read', /@Put\(':notificationId\/read'\)\s+async markRead/],
  ['N06', 'post', '/api/v1/me/notifications/read-all', /@Post\('read-all'\)[\s\S]*?async markAllRead/],
];
for (const [id, method, path, signature] of operations) {
  assert.equal(spec.paths[path]?.[method]?.operationId, id);
  assert.deepEqual(spec.paths[path][method].security, [{ BackendSession: [] }]);
  assert.ok(b6.includes('| ' + id + ' `' + method.toUpperCase() + ' ' + path + '`'));
  assert.match(controller, signature);
}
console.log('D12 N03–N06 isolated HTTP harness contract: 4/4 B6, controller, auth and OpenAPI signatures match; AppModule remains closed');
