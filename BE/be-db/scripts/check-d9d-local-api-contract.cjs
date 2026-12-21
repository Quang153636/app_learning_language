const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const root = path.resolve(__dirname, '../../..');
const read = (file) => fs.readFileSync(path.join(root, file), 'utf8');
const contract = JSON.parse(
  read('FE/docs/PHASE_D9D_LOCAL_OPENAPI_OVERLAY.json'),
);
const catalog = read('FE/docs/PHASE_B6_API_CONTRACTS.md');
const controller = read(
  'BE/be-db/src/modules/progress/learning-calendar.controller.ts',
);
const moduleSource = read('BE/be-db/src/modules/progress/progress.module.ts');
const service = read(
  'BE/be-db/src/modules/progress/learning-calendar.service.ts',
);

assert.equal(contract.openapi, '3.0.3');
const operations = Object.entries(contract.paths).flatMap(([route, methods]) =>
  Object.entries(methods).map(([method, operation]) => ({
    route,
    method,
    operation,
  })),
);
assert.deepEqual(
  operations.map(({ operation }) => operation.operationId).sort(),
  ['P04', 'P05'],
);
for (const { route, method, operation } of operations) {
  assert.ok(
    catalog.includes(
      `| ${operation.operationId} \`${method.toUpperCase()} ${route}\``,
    ),
  );
  assert.ok(operation.security?.some((entry) => 'BackendSession' in entry));
  assert.equal(
    operation.responses?.['200']?.content?.['application/json']?.schema?.$ref,
    '#/components/schemas/LearningCalendar',
  );
  assert.ok(operation.responses?.['200']?.headers?.ETag);
  assert.equal(operation.responses?.['409']?.$ref, '#/components/responses/Problem');
  assert.equal(
    operation.responses?.default?.$ref,
    '#/components/responses/Problem',
  );
  assert.ok(
    !operation.parameters?.some(
      (parameter) => parameter.name === 'X-Environment-Context-Version',
    ),
  );
}
const p04 = contract.paths['/api/v1/me/learning-calendar'].get;
const p05 = contract.paths['/api/v1/me/learning-timezone'].put;
assert.equal(p04.parameters, undefined);
assert.equal(
  p05.parameters?.[0]?.$ref,
  '#/components/parameters/CalendarIfMatch',
);
assert.equal(contract.components.parameters.CalendarIfMatch.required, true);
assert.equal(
  p05.requestBody?.content?.['application/json']?.schema?.$ref,
  '#/components/schemas/ChangeLearningTimezone',
);
assert.deepEqual(contract.components.schemas.ChangeLearningTimezone.required, [
  'zone',
]);
const calendar = contract.components.schemas.LearningCalendar;
assert.deepEqual(
  calendar.required.sort(),
  [
    'currentZone',
    'pendingZone',
    'transitionStartedAt',
    'transitionEndsAt',
    'version',
    'currentDay',
  ].sort(),
);
assert.match(controller, /@Controller\('me'\)/);
assert.match(controller, /@Get\('learning-calendar'\)/);
assert.match(controller, /@Put\('learning-timezone'\)/);
assert.equal(
  (controller.match(/@UseGuards\(AuthSessionGuard\)/g) ?? []).length,
  2,
);
assert.match(controller, /@Headers\('if-match'\)/);
assert.match(controller, /setHeader\('ETag'/);
assert.match(controller, /CALENDAR_NOT_INITIALIZED/);
assert.match(moduleSource, /LearningCalendarController/);
const readMethod = service
  .split('async readCalendar(')[1]
  ?.split('private calendarState(')[0];
assert.ok(readMethod);
assert.doesNotMatch(readMethod, /openDay\(|\.create\(|\.update\(/);
assert.match(
  service,
  /updateMany\(\{\s*where:\s*\{\s*accountId:\s*actor\.accountId,\s*version:\s*expectedVersion,\s*pendingZone:\s*null,?\s*\}/,
);
process.stdout.write(
  'D9D local contract: P04/P05 2/2 method, route, Account guard, DTO, ETag and read purity\n',
);
