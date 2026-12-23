const fs = require('node:fs');
const assert = require('node:assert/strict');
const path = require('node:path');
const root = path.resolve(__dirname, '..');
const api = JSON.parse(fs.readFileSync(path.join(root, '../../FE/docs/PHASE_D11_HARNESS_OPENAPI.json'), 'utf8'));
const expected = {
  U15a:['post','/api/v1/community/report-references'], U15:['post','/api/v1/community/reports'], U16:['get','/api/v1/me/moderation-cases'],
  M07: ['get', '/api/v1/policies/current'], M08: ['post', '/api/v1/me/community-rule-acceptances'],
  U01: ['get', '/api/v1/environments/{environmentId}/community/feed'],
  U02: ['get', '/api/v1/community/posts/{postId}'], U06: ['get', '/api/v1/community/posts/{postId}/comments'],
  U10: ['put', '/api/v1/community/posts/{postId}/like'], U11: ['delete', '/api/v1/community/posts/{postId}/like'],
  U12a: ['put', '/api/v1/community/posts/{postId}/bookmark'], U12b: ['delete', '/api/v1/community/posts/{postId}/bookmark'],
  U04: ['patch', '/api/v1/community/posts/{postId}'], U08: ['patch', '/api/v1/community/comments/{commentId}'],
  U03: ['post', '/api/v1/environments/{environmentId}/community/posts'],
  U07: ['post', '/api/v1/community/posts/{postId}/comments'],
  U05: ['post', '/api/v1/community/posts/{postId}/deletion-confirmations'],
  U09: ['delete', '/api/v1/community/comments/{commentId}'],
};
const found = {};
for (const [route, methods] of Object.entries(api.paths)) for (const [method, op] of Object.entries(methods)) {
  assert(!found[op.operationId]); found[op.operationId] = [method, route];
  assert(['IMPLEMENTED_ISOLATED_TEST_HARNESS_ONLY', 'ISOLATED_HTTP_HARNESS_RUNTIME_BLOCKED'].includes(op['x-status']));
  if (op.operationId !== 'M07') assert.deepEqual(op.security, [{ BackendSession: [] }]);
}
assert.deepEqual(found, expected);
for (const [file, forbidden] of [['profile/profile.module.ts', 'CommunityPolicyController'], ['community/community.module.ts', 'CommunityFeedController']])
  assert(!fs.readFileSync(path.join(root, 'src/modules', file), 'utf8').includes(forbidden));
const policy = fs.readFileSync(path.join(root, 'src/modules/profile/community-policy.controller.ts'), 'utf8');
const reads = fs.readFileSync(path.join(root, 'src/modules/community/community-read.controller.ts'), 'utf8');
for (const route of ["@Controller('policies/current')", "@Controller('me/community-rule-acceptances')"]) assert(policy.includes(route));
for (const route of ["@Controller('environments/:environmentId/community/feed')", "@Controller('community/posts')", "@Get(':postId')", "@Get(':postId/comments')"]) assert(reads.includes(route));
assert(reads.includes('@UseGuards(AuthSessionGuard)')); assert(policy.includes('@UseGuards(AuthSessionGuard)'));
const docs = path.resolve(root, '../../FE/docs');
const read = name => fs.readFileSync(path.join(docs, name), 'utf8');
const design = JSON.parse(read('PHASE_D11_PROPOSED_OPENAPI_DELTA.json'));
const inventory = name => {
  const rows = [...read(name).matchAll(/^\| ([A-Z]\d\d[a-z]?) (?:\| )?\x60((?:POST|PATCH|DELETE|GET|PUT) [^\x60]+)\x60/gm)];
  assert.equal(rows.length, 108, name);
  assert.equal(new Set(rows.map(m => m[1])).size, 108, name);
  assert.equal(new Set(rows.map(m => m[2])).size, 108, name);
  return Object.fromEntries(rows.map(m => [m[1], m[2]]));
};
const catalog = inventory('PHASE_B6_API_CONTRACTS.md');
assert.deepEqual(inventory('PHASE_D6_BACKEND_FLUTTER_COVERAGE_MATRIX.md'), catalog);
for (const doc of [api, design]) {
  const ids = new Set();
  for (const [route, methods] of Object.entries(doc.paths)) for (const [method, op] of Object.entries(methods)) {
    assert.equal(catalog[op.operationId], method.toUpperCase() + ' ' + route);
    assert(!ids.has(op.operationId));
    ids.add(op.operationId);
  }
  for (const [, ref] of JSON.stringify(doc).matchAll(/"\$ref":"#\/([^"]+)"/g))
    assert(ref.split('/').reduce((node, key) => node?.[key], doc), ref);
}
const issue = design.paths['/api/v1/community/report-references'].post;
assert.equal(issue.operationId, 'U15a');
assert.equal(issue['x-status'], 'ISOLATED_HTTP_HARNESS_RUNTIME_BLOCKED');
const safety=fs.readFileSync(path.join(root,'test/d11-safety.controller.ts'),'utf8');
const interactions=fs.readFileSync(path.join(root,'test/d11-interaction.controller.ts'),'utf8');
const content=fs.readFileSync(path.join(root,'test/d11-content.controller.ts'),'utf8');
for (const decorator of ["@Patch('community/posts/:postId')", "@Patch('community/comments/:commentId')",
  "@Post('environments/:environmentId/community/posts')", "@Post('community/posts/:postId/comments')",
  "@Post('community/posts/:postId/deletion-confirmations')", "@Delete('community/comments/:commentId')"])
  assert(content.includes(decorator));
for (const [id, decorator] of [['U10', "@Put(':postId/like')"], ['U11', "@Delete(':postId/like')"], ['U12a', "@Put(':postId/bookmark')"], ['U12b', "@Delete(':postId/bookmark')"]]) {
  const [verb,route] = expected[id];
  assert.equal(api.paths[route][verb]['x-status'], 'ISOLATED_HTTP_HARNESS_RUNTIME_BLOCKED');
  assert(api.paths[route][verb].responses[412]);
  assert(interactions.includes(decorator));
}
for(const [id,method,code] of [['U15a','Post',201],['U15','Post',202],['U16','Get',200]]){
 const [verb,route]=expected[id];
 const op=api.paths[route][verb];
 assert(op.responses[code]);
 assert(op.responses[429].headers['Retry-After']);
 assert(safety.includes("@"+method+"('"+route.slice(8)+"')"));
}
assert(safety.replace(/\s/g,'').includes('@UseGuards(AuthSessionGuard,SafetyQuota)'));
assert.equal(api.components.schemas.MyCasePage.properties.items.items.additionalProperties,false);
assert.deepEqual(issue.security, [{ BackendSession: [] }]);
assert.equal(issue.parameters[0].$ref, '#/components/parameters/ContextVersion');
assert.deepEqual(design.components.schemas.ReferenceRequest.properties.targetKind.enum, ['POST', 'COMMENT']);
assert.deepEqual(design.components.schemas.ReferencedReport.properties.targetKind.enum, ['ACCOUNT', 'POST', 'COMMENT']);
assert.equal(design.components.schemas.ReportReference.additionalProperties, false);
assert(api.components.schemas.PostDetail.properties.acceptedRevisionId);
assert(api.components.schemas.CommentPage.properties.items.items.required.includes('acceptedRevisionId'));
for (const module of ['app.module.ts','modules/community/community.module.ts','modules/moderation/moderation.module.ts','modules/profile/profile.module.ts']) {
  const content = fs.readFileSync(path.join(root, 'src', module), 'utf8');
  assert.doesNotMatch(content, /Community(Policy|Acceptance|Feed|PostRead)Controller|Moderation(Safety|Appeal)Service|D11(Content|Interaction|Safety)Controller/);
}
assert(fs.readFileSync(path.join(root,'src/modules/moderation/moderation.module.ts'),'utf8').includes('denyAllModerationAuthority'));
console.log('D11 HTTP harness 18/18, B6 and D6 match 108 IDs and paths, writes isolated, staff deny-all');
