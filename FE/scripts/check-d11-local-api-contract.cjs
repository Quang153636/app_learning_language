const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');
const root = path.resolve(__dirname, '../..');
const read = (name) => fs.readFileSync(path.join(root, name), 'utf8');
const overlay = JSON.parse(read('FE/docs/PHASE_D11_LOCAL_OPENAPI_OVERLAY.json'));
const catalog = read('FE/docs/PHASE_B6_API_CONTRACTS.md');
const controller = read('BE/be-db/src/modules/community/community-block.controller.ts');
const moduleSource = read('BE/be-db/src/modules/community/community.module.ts');
const operations = Object.entries(overlay.paths).flatMap(([route, methods]) =>
  Object.entries(methods).map(([method, contract]) => ({route, method, contract})));
assert.deepEqual(operations.map(({contract}) => contract.operationId).sort(), ['U13a', 'U13b', 'U14']);
for (const {route, method, contract} of operations) {
  assert.ok(catalog.includes(`| ${contract.operationId} \`${method.toUpperCase()} ${route}\``));
  assert.ok(contract.security.some((value) => 'BackendSession' in value));
  assert.ok(contract.responses.default);
}
assert.match(controller, /@Controller\('me\/blocked-accounts'\)/);
assert.match(controller, /@UseGuards\(AuthSessionGuard\)/);
assert.match(controller, /@Get\(\)/);
assert.match(controller, /@Put\(':accountId'\)/);
assert.match(controller, /@Delete\(':accountId'\)/);
assert.match(controller, /@Headers\('if-match'\)/);
assert.match(controller, /@HttpCode\(204\)/);
assert.match(controller, /setHeader\('ETag'/);
assert.match(moduleSource, /CommunityBlockController/);
assert.equal(overlay.components.parameters.BlockIfMatch.required, true);
assert.deepEqual(overlay.components.schemas.BlockState.required.sort(), ['accountId', 'active', 'version']);
process.stdout.write('D11 local contract: U13a/U13b/U14 3/3 method, route, session, relation version and DTO\n');
