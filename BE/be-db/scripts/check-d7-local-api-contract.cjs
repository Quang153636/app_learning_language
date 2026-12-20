const fs = require('node:fs');
const path = require('node:path');
const ts = require('typescript');
const Ajv = require('ajv');

const root = path.resolve(__dirname, '../../..');
const b6 = fs.readFileSync(path.join(root, 'FE/docs/PHASE_B6_API_CONTRACTS.md'), 'utf8');
const document = JSON.parse(fs.readFileSync(path.join(root, 'FE/docs/PHASE_D7_LOCAL_OPENAPI_OVERLAY.json'), 'utf8'));
const cameraClient = fs.readFileSync(path.join(root, 'FE/lib/features/camera/data/camera_remote_repository.dart'), 'utf8');
const vocabularyClient = fs.readFileSync(path.join(root, 'FE/lib/features/vocabulary/data/vocabulary_draft_remote_repository.dart'), 'utf8');
const runtimePage = fs.readFileSync(path.join(root, 'FE/lib/features/camera/presentation/pages/local_camera_flow_page.dart'), 'utf8');
const resultPage = fs.readFileSync(path.join(root, 'FE/lib/features/vocabulary/presentation/pages/vocabulary_result_page.dart'), 'utf8');
const cameraDto = fs.readFileSync(path.join(root, 'BE/be-db/src/modules/camera/camera-http.dto.ts'), 'utf8');
const vocabularyDto = fs.readFileSync(path.join(root, 'BE/be-db/src/modules/vocabulary/vocabulary-http.dto.ts'), 'utf8');

// The approved ten-operation D7 overlay remains separate from the historical C7.3 30-route artifact.
const expected = [
  ['C01', 'POST', '/api/v1/environments/{environmentId}/camera-requests', '202', 'CameraRequest', 'multipart/form-data', true, true, cameraClient, '/environments/$environmentId/camera-requests'],
  ['C02', 'GET', '/api/v1/camera-requests/{requestId}', '200', 'CameraRequest', null, false, false, cameraClient, '/camera-requests/$requestId'],
  ['C03', 'POST', '/api/v1/camera-requests/{requestId}/detection-retries', '202', 'CameraRequest', 'application/json', false, false, cameraClient, '/camera-requests/$requestId/detection-retries'],
  ['C04', 'DELETE', '/api/v1/camera-requests/{requestId}', '204', null, 'application/json', false, false, cameraClient, '/camera-requests/$requestId'],
  ['C05', 'POST', '/api/v1/camera-requests/{requestId}/selections', '201', 'SelectedObject', 'application/json', false, false, cameraClient, '/camera-requests/$requestId/selections'],
  ['V01', 'POST', '/api/v1/camera-requests/{requestId}/candidates/{candidateId}/drafts', '202', 'VocabularyDraft', null, false, true, vocabularyClient, '/camera-requests/$requestId/candidates/$candidateId/drafts'],
  ['V02', 'GET', '/api/v1/vocabulary-drafts/{draftId}', '200', 'VocabularyDraft', null, false, false, vocabularyClient, '/vocabulary-drafts/$draftId'],
  ['V03', 'PATCH', '/api/v1/vocabulary-drafts/{draftId}', '200', 'VocabularyDraft', 'application/json', false, false, vocabularyClient, '/vocabulary-drafts/$draftId'],
  ['V04', 'POST', '/api/v1/vocabulary-drafts/{draftId}/regenerations', '202', 'VocabularyDraft', 'application/json', false, false, vocabularyClient, '/vocabulary-drafts/$draftId/regenerations'],
  ['V05', 'POST', '/api/v1/vocabulary-drafts/{draftId}/save', '201', 'SavedVocabulary', 'application/json', true, false, vocabularyClient, '/vocabulary-drafts/$draftId/save'],
];
const errors = [];
const catalog = new Map();
for (const m of b6.matchAll(/^\|\s*([A-Z][0-9]+[a-z]?)\s+`(GET|POST|PUT|PATCH|DELETE) ([^`]+)`/gm)) {
  if (!catalog.has(m[1])) catalog.set(m[1], `${m[2]} ${m[3]}`);
}
function decorator(node, name) {
  for (const value of ts.getDecorators(node) ?? []) {
    const call = value.expression;
    if (ts.isCallExpression(call) && ts.isIdentifier(call.expression) && call.expression.text === name) return call;
  }
  return null;
}
function literal(call) {
  const arg = call?.arguments[0];
  return arg && ts.isStringLiteral(arg) ? arg.text : '';
}
function files(folder) {
  return fs.readdirSync(folder, { withFileTypes: true }).flatMap((entry) => {
    const target = path.join(folder, entry.name);
    return entry.isDirectory() ? files(target) : entry.name.endsWith('.controller.ts') ? [target] : [];
  });
}
const exposed = new Map();
for (const file of files(path.join(root, 'BE/be-db/src'))) {
  const source = ts.createSourceFile(file, fs.readFileSync(file, 'utf8'), ts.ScriptTarget.Latest, true);
  for (const statement of source.statements) {
    if (!ts.isClassDeclaration(statement)) continue;
    const controller = decorator(statement, 'Controller');
    if (!controller) continue;
    for (const member of statement.members) {
      if (!ts.isMethodDeclaration(member)) continue;
      for (const method of ['Get', 'Post', 'Put', 'Patch', 'Delete']) {
        const action = decorator(member, method);
        if (!action) continue;
        const route = `/api/v1/${literal(controller)}/${literal(action)}`
          .replace(/\/+/g, '/').replace(/\/$/u, '').replace(/:([A-Za-z][A-Za-z0-9]*)/gu, '{$1}');
        exposed.set(`${method.toUpperCase()} ${route}`, { member, source });
      }
    }
  }
}
if (document.openapi !== '3.0.3') errors.push('D7 OpenAPI version is not 3.0.3');
const operations = Object.entries(document.paths ?? {}).flatMap(([route, methods]) =>
  Object.entries(methods).filter(([method]) => ['get', 'post', 'put', 'patch', 'delete'].includes(method)).map(([method, operation]) => ({ route, method, operation })));
if (operations.length !== 10 || new Set(operations.map((item) => item.operation.operationId)).size !== 10)
  errors.push(`Expected exactly 10 distinct D7 OpenAPI operations; found ${operations.length}`);

for (const [id, method, route, status, schema, contentType, idempotent, location, client, clientPath] of expected) {
  const signature = `${method} ${route}`;
  if (catalog.get(id) !== signature) errors.push(`${id}: B6 signature differs from D7`);
  const controller = exposed.get(signature);
  if (!controller) errors.push(`${id}: Backend controller decorator is missing`);
  else {
    const { member, source } = controller;
    if (!decorator(member, 'UseGuards')?.getText(source).includes('AuthSessionGuard')) errors.push(`${id}: session guard is missing`);
    const code = decorator(member, 'HttpCode');
    if ((code ? code.arguments[0]?.getText(source) : method === 'POST' ? '201' : '200') !== status)
      errors.push(`${id}: Backend success status differs`);
    const methodSource = member.getText(source);
    if (!methodSource.includes("@Headers('x-environment-context-version')")) errors.push(`${id}: Backend context header is missing`);
    if (idempotent && !methodSource.includes("@Headers('idempotency-key')")) errors.push(`${id}: Backend idempotency header is missing`);
    if (location && !/setHeader\(\s*['"]Location['"]/u.test(methodSource)) errors.push(`${id}: Backend Location header is missing`);
  }
  if (!client.includes(clientPath)) errors.push(`${id}: Flutter adapter path is missing`);
  const operation = document.paths?.[route]?.[method.toLowerCase()];
  if (!operation || operation.operationId !== id) { errors.push(`${id}: D7 OpenAPI method/path is missing`); continue; }
  if (!operation.security?.some((entry) => Object.hasOwn(entry, 'BackendSession'))) errors.push(`${id}: OpenAPI opaque session security is missing`);
  const params = new Map((operation.parameters ?? []).map((value) => [value.name, value]));
  for (const match of route.matchAll(/\{([^}]+)\}/g)) if (params.get(match[1])?.in !== 'path' || !params.get(match[1])?.required) errors.push(`${id}: path parameter ${match[1]} is missing`);
  if (params.get('X-Environment-Context-Version')?.in !== 'header' || !params.get('X-Environment-Context-Version')?.required) errors.push(`${id}: OpenAPI context header is missing`);
  if (idempotent !== !!params.get('Idempotency-Key')?.required) errors.push(`${id}: OpenAPI idempotency header differs`);
  if (contentType !== (Object.keys(operation.requestBody?.content ?? {})[0] ?? null)) errors.push(`${id}: request Content-Type differs`);
  if (!operation.responses?.[status]) errors.push(`${id}: success response ${status} is missing`);
  const successSchema = operation.responses?.[status]?.content?.['application/json']?.schema?.$ref;
  if (successSchema !== (schema ? `#/components/schemas/${schema}` : undefined)) errors.push(`${id}: success schema differs`);
  if (status === '204' && operation.responses?.[status]?.content) errors.push(`${id}: 204 must not carry a body`);
  if (location && !operation.responses?.[status]?.headers?.Location) errors.push(`${id}: OpenAPI Location header is missing`);
  if (!operation.responses?.default?.content?.['application/problem+json']?.schema) errors.push(`${id}: Problem response is missing`);
}
if (!cameraClient.includes("'localFixturePurposeAccepted': 'true'")) errors.push('Flutter C01 local-purpose flag is missing');
if (!document.paths?.['/api/v1/environments/{environmentId}/camera-requests']?.post?.requestBody?.content?.['multipart/form-data']?.schema) errors.push('C01 multipart request is missing');
const requiredFields = {
  LocalCameraUpload: ['image', 'localFixturePurposeAccepted'],
  CameraRequest: ['requestId', 'status', 'version', 'generation', 'useExpiresAt', 'cleanupDueAt', 'width', 'height', 'candidates', 'selectedCandidateId', 'failureCode'],
  VersionRequest: ['expectedVersion'],
  SelectionRequest: ['expectedVersion', 'candidateId'],
  SelectedObject: ['requestId', 'candidateId', 'label', 'box', 'uncertainty'],
  VocabularyDraft: ['draftId', 'status', 'version', 'generation', 'environmentId', 'language', 'sourceRequestId', 'sourceCandidateId', 'sourceLabel', 'sourceBox', 'content', 'duplicateCandidates', 'savedItemId'],
  EditDraftRequest: ['expectedVersion'],
  RegenerateDraftRequest: ['expectedVersion', 'reason'],
  SaveDraftRequest: ['expectedVersion', 'sourceRequestId', 'sourceCandidateId', 'duplicateReview', 'collectionIds'],
  SavedVocabulary: ['itemId', 'environmentId', 'term', 'meaningVi', 'contentVersion', 'materialVersion', 'savedAt', 'replayed'],
};
for (const [name, fields] of Object.entries(requiredFields)) {
  const shape = document.components?.schemas?.[name];
  if (!shape || fields.some((field) => !shape.required?.includes(field) || !Object.hasOwn(shape.properties ?? {}, field)))
    errors.push(`${name}: required DTO shape differs`);
}
const upload = document.components?.schemas?.LocalCameraUpload;
if (upload?.properties?.localFixturePurposeAccepted?.enum?.join() !== 'true' || upload?.properties?.image?.format !== 'binary')
  errors.push('C01 fixture purpose/image schema differs');
if (Object.hasOwn(upload?.properties ?? {}, 'cloudPurposeAccepted')) errors.push('C01 local overlay must not imply Cloud consent');
if (!document.paths?.['/api/v1/vocabulary-drafts/{draftId}/save']?.post?.responses?.['200']?.content?.['application/json']?.schema)
  errors.push('V05 idempotent 200 replay response is missing');
if (!vocabularyClient.includes('Future<VocabularyDraftState> regenerate(')) errors.push('V04 typed adapter is missing');
if (runtimePage.includes('.regenerate(') || resultPage.includes('.regenerate(')) errors.push('V04 UI action appeared without Owner approval');
for (const [name, field] of [['CameraVersionBody', 'expectedVersion'], ['CameraSelectionBody', 'candidateId']])
  if (!cameraDto.includes(`class ${name}`) || !cameraDto.includes(`${field}!:`)) errors.push(`${name}: Backend DTO field missing`);
for (const [name, field] of [['EditDraftBody', 'expectedVersion'], ['RegenerateDraftBody', 'reason'], ['SaveDraftBody', 'duplicateReview']])
  if (!vocabularyDto.includes(`class ${name}`) || !vocabularyDto.includes(`${field}!:`)) errors.push(`${name}: Backend DTO field missing`);
const names = new Set(Object.keys(document.components?.schemas ?? {}));
for (const match of JSON.stringify(document).matchAll(/#\/components\/schemas\/([A-Za-z][A-Za-z0-9]*)/gu))
  if (!names.has(match[1])) errors.push(`OpenAPI unresolved schema ${match[1]}`);
const ajv = new Ajv({ strict: false });
ajv.addFormat('uuid', /^[0-9a-f-]{36}$/iu);
ajv.addFormat('date-time', { type: 'string', validate: (value) => !Number.isNaN(Date.parse(value)) });
ajv.addFormat('binary', { type: 'string', validate: () => true });
for (const [name, value] of Object.entries(document.components?.schemas ?? {})) {
  try { ajv.compile({ ...value, components: document.components }); }
  catch (error) { errors.push(`OpenAPI schema ${name} does not compile: ${error.message}`); }
}
if (errors.length) {
  process.stderr.write(`${errors.join('\n')}\n`);
  process.exitCode = 1;
} else {
  process.stdout.write('D7 local contract: 10/10 B6, guarded Backend routes, Flutter paths and OpenAPI overlay match; V04 adapter only\n');
}
