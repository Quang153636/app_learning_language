const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const root = path.resolve(__dirname, '../..');
const read = (p) => fs.readFileSync(path.join(root, p), 'utf8');
const spec = JSON.parse(read('FE/docs/PHASE_D9BC_LOCAL_OPENAPI_OVERLAY.json'));
const b6 = read('FE/docs/PHASE_B6_API_CONTRACTS.md');
assert.equal(spec.openapi, '3.0.3');
const operations = Object.entries(spec.paths).flatMap(([route, methods]) =>
  Object.entries(methods).map(([method, op]) => ({ route, method, op })));
assert.deepEqual(operations.map(({ op }) => op.operationId).sort(), ['E05', 'I14', 'L07', 'V08']);
for (const { route, method, op } of operations) {
  assert.match(b6, new RegExp(`\\| ${op.operationId} \\x60${method.toUpperCase()} ${route.replaceAll(/[{}]/g, (c) => c === '{' ? '\\{' : '\\}')}\\x60`));
  assert.ok(op.security?.some((entry) => 'BackendSession' in entry));
  assert.ok(op.requestBody?.content?.['application/json']?.schema?.$ref);
  assert.ok(op.responses?.default?.$ref);
}
for (const id of ['V08', 'L07', 'E05']) {
  const op = operations.find(({ op }) => op.operationId === id).op;
  const params = op.parameters.map((item) => item.$ref);
  assert.ok(params.includes('#/components/parameters/ContextVersion'));
  assert.ok(params.includes('#/components/parameters/IfMatch'));
}
assert.ok(operations.find(({ op }) => op.operationId === 'E05').op.parameters.some(
  (item) => item.$ref === '#/components/parameters/IdempotencyKey'));
assert.ok(operations.find(({ op }) => op.operationId === 'V08').op.responses['204']);
assert.ok(operations.find(({ op }) => op.operationId === 'L07').op.responses['204']);
assert.ok(operations.find(({ op }) => op.operationId === 'I14').op.responses['201']);
assert.ok(operations.find(({ op }) => op.operationId === 'E05').op.responses['200']);
const sources = [
  ['V08', 'BE/be-db/src/modules/vocabulary/vocabulary.controller.ts', /@Post\(':itemId\/deletion-confirmations'\)/],
  ['L07', 'BE/be-db/src/modules/library/collection.controller.ts', /@Post\(':collectionId\/deletion-confirmations'\)/],
  ['I14', 'BE/be-db/src/modules/identity-access/auth.controller.ts', /@Post\('me\/reauthentications'\)/],
  ['E05', 'BE/be-db/src/flows/environment-lifecycle/environment.controller.ts', /@Post\(':environmentId\/deletion-confirmations'\)/],
];
for (const [id, file, pattern] of sources) {
  const source = read(file);
  assert.match(source, pattern, id);
  assert.match(source, /@UseGuards\(AuthSessionGuard\)/, id);
}
assert.match(read('FE/lib/features/vocabulary/data/library_deletion_remote_repository.dart'), /confirmDeletion/);
assert.match(read('FE/lib/features/learning_environment/data/environment_deletion_remote_repository.dart'), /ENVIRONMENT_DELETE/);
assert.match(read('FE/lib/features/learning_environment/presentation/pages/local_learning_pages.dart'), /localDeleteEnvironmentConfirm/);
process.stdout.write('D9B/C local contract: V08/L07/I14/E05 4/4 method, route, auth, context, version, DTO and Flutter binding\n');
