const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const root = path.resolve(__dirname, '../..');
const read = (name) => fs.readFileSync(path.join(root, name), 'utf8');
const spec = JSON.parse(read('FE/docs/PHASE_D9A_LOCAL_OPENAPI_OVERLAY.json'));
const b6 = read('FE/docs/PHASE_B6_API_CONTRACTS.md');
const backend = read('BE/be-db/src/modules/vocabulary/vocabulary.controller.ts');
const service = read('BE/be-db/src/modules/vocabulary/pronunciation.service.ts');
const adapter = read('FE/lib/features/vocabulary/data/pronunciation_remote_repository.dart');
const transport = read('FE/lib/core/networking/backend_api_client.dart');
const runtime = read('FE/lib/features/vocabulary/presentation/pages/local_library_page.dart');

assert.equal(spec.openapi, '3.0.3');
const operations = Object.entries(spec.paths).flatMap(([route, methods]) =>
  Object.entries(methods).map(([method, operation]) => ({ route, method, operation })));
assert.deepEqual(operations.map(({ operation }) => operation.operationId).sort(), ['V09', 'V10']);
for (const [id, method, route, success] of [
  ['V09', 'get', '/api/v1/pronunciations', '200'],
  ['V10', 'post', '/api/v1/pronunciation-requests', '202'],
]) {
  assert.match(b6, new RegExp(`\\| ${id} \\x60${method.toUpperCase()} ${route}\\x60`));
  const op = spec.paths[route]?.[method];
  assert.equal(op.operationId, id);
  assert.ok(op.security?.some((entry) => 'BackendSession' in entry));
  assert.ok(op.parameters?.some((param) => param.name === 'X-Environment-Context-Version' && param.required));
  assert.ok(op.responses?.[success]?.content?.['application/json']?.schema?.$ref);
  assert.ok(op.responses?.default?.content?.['application/problem+json']?.schema?.$ref);
}
assert.ok(spec.paths['/api/v1/pronunciation-requests'].post.responses['202'].headers.Location);
assert.ok(spec.paths['/api/v1/pronunciation-requests'].post.requestBody.content['application/json']);
assert.deepEqual(spec.components.schemas.AudioAvailability.required.sort(),
  ['status', 'contentVersion', 'playbackUrl', 'failureCode'].sort());
assert.match(backend, /@Controller\('pronunciations'\)/);
assert.match(backend, /@Controller\('pronunciation-requests'\)/);
assert.equal((backend.match(/@UseGuards\(AuthSessionGuard\)/g) ?? []).length >= 3, true);
assert.match(backend, /@HttpCode\(202\)/);
assert.match(backend, /setHeader\('Location'/);
assert.match(service, /assertActiveContextInTransaction/);
assert.match(service, /audioContentVersion/);
assert.match(adapter, /path: '\/pronunciations'/);
assert.match(adapter, /path: '\/pronunciation-requests'/);
assert.match(adapter, /path: '\/pronunciations\/audio'/);
assert.match(transport, /'Authorization'/);
assert.match(transport, /'X-Environment-Context-Version'/);
assert.match(transport, /'audio\/wav'/);
assert.match(runtime, /PronunciationFlow/);
process.stdout.write('D9A local contract: V09/V10 2/2 method, path, guard, context, DTO, Location, Flutter binding; playback helper checked separately\n');
