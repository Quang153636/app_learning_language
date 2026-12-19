const fs = require('node:fs');
const path = require('node:path');
const ts = require('typescript');
const Ajv = require('ajv');

const root = path.resolve(__dirname, '../../..');
const b6 = fs.readFileSync(path.join(root, 'FE/docs/PHASE_B6_API_CONTRACTS.md'), 'utf8');
const handoff = fs.readFileSync(path.join(root, 'FE/docs/PHASE_C7_2_LOCAL_API_HANDOFF.md'), 'utf8');
const block = handoff.split('<!-- C7.2 local contract rows begin -->')[1]?.split('<!-- C7.2 local contract rows end -->')[0];
if (!block) throw new Error('C7.2 local contract table is missing');

const rowPattern = /^\|\s*([A-Z][0-9]+[a-z]?)\s*\|\s*`(GET|POST|PUT|PATCH|DELETE) ([^`]+)`\s*\|\s*([^|]+)\|\s*([^|]+)\|\s*([^|]+)\|\s*([^|]+)\|/gm;
const selected = [...block.matchAll(rowPattern)].map((match) => ({ id: match[1], method: match[2], route: match[3],
  headers: match[5].trim(), request: match[6].trim(), success: match[7].trim() }));
if (selected.length !== 30 || new Set(selected.map((item) => item.id)).size !== 30)
  throw new Error(`Expected 30 distinct selected operations, found ${selected.length}`);

const catalog = new Map();
for (const match of b6.matchAll(/^\|\s*([A-Z][0-9]+[a-z]?)\s+`(GET|POST|PUT|PATCH|DELETE) ([^`]+)`/gm)) {
  if (!catalog.has(match[1])) catalog.set(match[1], `${match[2]} ${match[3]}`);
}

function decoratorCall(node, name) {
  for (const decorator of ts.getDecorators(node) ?? []) {
    const expression = decorator.expression;
    if (ts.isCallExpression(expression) && ts.isIdentifier(expression.expression) && expression.expression.text === name)
      return expression;
  }
  return null;
}

function literalPath(call) {
  const argument = call?.arguments[0];
  return argument && ts.isStringLiteral(argument) ? argument.text : '';
}

function controllerFiles(folder) {
  return fs.readdirSync(folder, { withFileTypes: true }).flatMap((entry) => {
    const file = path.join(folder, entry.name);
    return entry.isDirectory() ? controllerFiles(file) : entry.name.endsWith('.controller.ts') ? [file] : [];
  });
}

const exposed = new Set();
for (const file of controllerFiles(path.join(root, 'BE/be-db/src'))) {
  const source = ts.createSourceFile(file, fs.readFileSync(file, 'utf8'), ts.ScriptTarget.Latest, true);
  for (const statement of source.statements) {
    if (!ts.isClassDeclaration(statement)) continue;
    const controller = decoratorCall(statement, 'Controller');
    if (!controller) continue;
    for (const member of statement.members) {
      if (!ts.isMethodDeclaration(member)) continue;
      for (const method of ['Get', 'Post', 'Put', 'Patch', 'Delete']) {
        const action = decoratorCall(member, method);
        if (!action) continue;
        const route = `/api/v1/${literalPath(controller)}/${literalPath(action)}`
          .replace(/\/+/g, '/').replace(/\/$/u, '').replace(/:([A-Za-z][A-Za-z0-9]*)/gu, '{$1}');
        exposed.add(`${method.toUpperCase()} ${route}`);
      }
    }
  }
}

const errors = [];
for (const item of selected) {
  const signature = `${item.method} ${item.route}`;
  if (catalog.get(item.id) !== signature) errors.push(`${item.id}: B6 has ${catalog.get(item.id) ?? 'no row'}, handoff has ${signature}`);
  if (!exposed.has(signature)) errors.push(`${item.id}: no matching controller decorator for ${signature}`);
}
const openApiFile = path.join(root, 'FE/docs/PHASE_C7_3_LOCAL_OPENAPI.json');
if (!fs.existsSync(openApiFile)) errors.push('C7.3 local OpenAPI artifact is missing');
else {
  const document = JSON.parse(fs.readFileSync(openApiFile, 'utf8'));
  if (document.openapi !== '3.0.3') errors.push('OpenAPI version must be 3.0.3');
  const operations = [];
  for (const [route, item] of Object.entries(document.paths ?? {})) {
    for (const [method, operation] of Object.entries(item)) {
      if (!['get', 'post', 'put', 'patch', 'delete'].includes(method)) continue;
      operations.push(operation.operationId);
      const selectedRow = selected.find((row) => row.id === operation.operationId);
      if (!selectedRow || selectedRow.route !== route || selectedRow.method.toLowerCase() !== method)
        errors.push(`OpenAPI operation ${operation.operationId ?? '?'} does not match the selected method/path`);
      if (!operation.responses || !Object.keys(operation.responses).some((status) => /^2[0-9][0-9]$/u.test(status)))
        errors.push(`OpenAPI operation ${operation.operationId ?? '?'} has no success response`);
      if (!operation.responses?.default?.content?.['application/problem+json']?.schema)
        errors.push(`OpenAPI operation ${operation.operationId ?? '?'} has no Problem response`);
      if (!selectedRow) continue;
      const expectedStatus = selectedRow.success.match(/^2[0-9][0-9]/u)?.[0];
      if (!expectedStatus || !operation.responses[expectedStatus] || Object.keys(operation.responses).filter((code) => code !== 'default').join() !== expectedStatus)
        errors.push(`OpenAPI operation ${selectedRow.id} has a mismatched success status`);
      const expectedBody = !['GET', 'DELETE'].includes(selectedRow.method);
      if (expectedBody !== !!operation.requestBody?.content?.['application/json']?.schema)
        errors.push(`OpenAPI operation ${selectedRow.id} has a mismatched JSON request body`);
      if ((expectedStatus === '204') !== !operation.responses[expectedStatus]?.content)
        errors.push(`OpenAPI operation ${selectedRow.id} has a mismatched success body`);
      const parameterNames = new Set((operation.parameters ?? []).filter((parameter) => parameter.in === 'header').map((parameter) => parameter.name));
      for (const [marker, name] of [['X', 'X-Environment-Context-Version'], ['K', 'Idempotency-Key'], ['M', 'If-Match']]) {
        if (selectedRow.headers.split(',').map((value) => value.trim().split(' ')[0]).includes(marker) !== parameterNames.has(name))
          errors.push(`OpenAPI operation ${selectedRow.id} has incorrect ${name} requirement`);
      }
      const needsBearer = !['I01', 'I03', 'I04', 'I05', 'I10'].includes(selectedRow.id);
      if (needsBearer !== !!operation.security?.some((entry) => Object.hasOwn(entry, 'BackendSession')))
        errors.push(`OpenAPI operation ${selectedRow.id} has incorrect bearer security`);
    }
  }
  if (operations.length !== 30 || new Set(operations).size !== 30)
    errors.push(`Expected 30 unique OpenAPI operations, found ${operations.length}`);
  const schemaNames = new Set(Object.keys(document.components?.schemas ?? {}));
  for (const match of JSON.stringify(document).matchAll(/#\/components\/schemas\/([A-Za-z][A-Za-z0-9]*)/gu)) {
    if (!schemaNames.has(match[1])) errors.push(`Unresolved OpenAPI schema reference ${match[1]}`);
  }
  if (document.components?.schemas?.EnvironmentList?.type !== 'array') errors.push('E01 list response must be an array');
  if (!document.components?.schemas?.SessionContext?.required?.includes('idleExpiresAt')) errors.push('I11 idle deadline missing');
  if (document.components?.schemas?.StudyStart?.properties?.mode?.enum?.join() !== 'FLASHCARD')
    errors.push('S01 local mode must be Flashcard only');
  const schemaCompiler = new Ajv({ strict: false });
  schemaCompiler.addFormat('uuid', /^[0-9a-f-]{36}$/iu);
  schemaCompiler.addFormat('date-time', { type: 'string', validate: (value) => !Number.isNaN(Date.parse(value)) });
  schemaCompiler.addFormat('email', /^[^@\s]+@[^@\s]+$/u);
  schemaCompiler.addFormat('password', { type: 'string', validate: () => true });
  for (const [name, schema] of Object.entries(document.components?.schemas ?? {})) {
    try { schemaCompiler.compile({ ...schema, components: document.components }); }
    catch (error) { errors.push(`OpenAPI schema ${name} is not compilable: ${error.message}`); }
  }
}
if (errors.length) {
  process.stderr.write(`${errors.join('\n')}\n`);
  process.exitCode = 1;
} else {
  process.stdout.write(`C7 local contract: ${selected.length}/30 B6, controller and OpenAPI signatures match\n`);
}
