const fs = require('node:fs');
const path = require('node:path');

const root = path.resolve(__dirname, '../../..');
const handoff = fs.readFileSync(path.join(root, 'FE/docs/PHASE_C7_2_LOCAL_API_HANDOFF.md'), 'utf8');
const rows = handoff.split('<!-- C7.2 local contract rows begin -->')[1]?.split('<!-- C7.2 local contract rows end -->')[0];
if (!rows) throw new Error('Selected handoff table missing');
const selected = [...rows.matchAll(/^\|\s*([A-Z][0-9]+[a-z]?)\s*\|\s*`(GET|POST|PUT|PATCH|DELETE) ([^`]+)`\s*\|\s*([^|]+)\|\s*([^|]+)\|/gm)]
  .map((match) => ({ id: match[1], method: match[2].toLowerCase(), route: match[3], lane: match[4].trim(), headers: match[5].trim() }));
if (selected.length !== 30) throw new Error(`Expected 30 selected operations; got ${selected.length}`);

const string = { type: 'string' };
const uuid = { type: 'string', format: 'uuid' };
const dateTime = { type: 'string', format: 'date-time' };
const integer = { type: 'integer' };
const boolean = { type: 'boolean' };
const decimal = { type: 'string', pattern: '^(0|[1-9][0-9]*)$' };
const positiveDecimal = { type: 'string', pattern: '^[1-9][0-9]*$' };
const nullable = (schema) => ({ ...schema, nullable: true });
const array = (items) => ({ type: 'array', items });
const ref = (name) => ({ $ref: `#/components/schemas/${name}` });
const object = (properties, required = Object.keys(properties)) => ({ type: 'object', required, properties, additionalProperties: false });
const page = (items) => object({ items: array(items), nextCursor: nullable(string), hasMore: boolean });
const vocabStates = object({ NOT_STUDIED: integer, LEARNING: integer, NEEDS_REVIEW: integer, MASTERED: integer });
const streak = object({ current: integer, longest: integer, atRisk: boolean });

const schemas = {
  Problem: object({ type: string, title: string, status: integer, detail: string, code: string,
    correlationId: uuid, retry: { type: 'string', enum: ['none', 'later'] } }),
  RegistrationStart: object({ email: { type: 'string', format: 'email' }, displayName: string,
    password: { type: 'string', minLength: 15, format: 'password' }, termsAccepted: boolean,
    privacyAcknowledged: boolean, termsVersion: string, privacyVersion: string }),
  RegistrationAttempt: object({ attemptId: uuid, flowSecret: string }),
  FlowSecret: object({ flowSecret: string }),
  OtpCheck: object({ flowSecret: string, code: { type: 'string', pattern: '^[0-9]{6}$' } }),
  RegistrationCompletion: object({ flowSecret: string, termsVersion: string, privacyVersion: string,
    termsAccepted: boolean, privacyAcknowledged: boolean }),
  SignIn: object({ email: { type: 'string', format: 'email' }, password: string, rememberMe: boolean }),
  Accepted: object({ accepted: boolean }),
  Verified: object({ verified: boolean }),
  AccountEntry: object({ accountId: uuid }),
  SessionEntry: object({ token: { type: 'string', pattern: '^[0-9a-f]{64}$' }, sessionId: uuid,
    accountId: uuid, absoluteExpiresAt: dateTime }),
  SessionContext: object({ accountId: uuid, sessionId: uuid, status: { type: 'string', enum: ['ACTIVE'] },
    absoluteExpiresAt: dateTime, idleExpiresAt: dateTime, activeEnvironmentId: nullable(uuid), contextVersion: decimal }),
  EnvironmentCreate: object({ language: { type: 'string', enum: ['EN', 'ZH', 'JA', 'KO'] },
    goal: { type: 'integer', enum: [5, 10, 20] }, confirmedLearningZone: string }, ['language', 'goal']),
  EnvironmentSwitch: object({ environmentId: uuid, expectedContextVersion: decimal }),
  EnvironmentActive: object({ environmentId: uuid, contextVersion: decimal }),
  GoalChange: object({ goal: { type: 'integer', enum: [5, 10, 20] } }),
  GoalState: object({ currentGoal: integer, pendingGoal: nullable(integer), pendingFromOrdinal: nullable(decimal), version: integer }),
  ProgressOverview: object({ environmentId: uuid, learningDayId: uuid, learningDayOrdinal: decimal,
    goalTarget: integer, pendingGoal: nullable(integer), distinctItemsToday: integer, xpToday: integer,
    goalCompleted: boolean, streak, dueCount: integer, vocabularyStates: vocabStates }),
  EnvironmentSummary: object({ id: uuid, version: integer, environmentEtag: string,
    language: string, active: boolean, currentGoal: integer, pendingGoal: nullable(integer),
    pendingFromOrdinal: nullable(decimal), goalVersion: integer, goalEtag: string,
    progress: ref('ProgressOverview') }),
  EnvironmentCreated: object({ id: uuid, version: integer, environmentEtag: string,
    language: string, active: boolean, currentGoal: integer, pendingGoal: nullable(integer),
    pendingFromOrdinal: nullable(decimal), goalVersion: integer, goalEtag: string }),
  CollectionName: object({ name: { type: 'string', minLength: 1, maxLength: 60 } }),
  Collection: object({ id: uuid, name: string, version: integer, itemCount: integer }),
  CollectionPage: page(ref('Collection')),
  MembershipPair: object({ collectionId: uuid, itemId: uuid, expectedVersion: { type: 'integer', minimum: 1 } }),
  MembershipAdd: object({ pairs: { type: 'array', minItems: 1, maxItems: 50, items: ref('MembershipPair') } }),
  AcceptedPair: object({ collectionId: uuid, itemId: uuid }),
  MembershipResult: object({ acceptedPairs: array(ref('AcceptedPair')), collections: array(ref('Collection')) }),
  VocabularyBrowseItem: object({ id: uuid, environmentId: uuid, term: nullable(string), readingText: nullable(string),
    readingKind: nullable(string), meaningVi: nullable(string), exampleTarget: nullable(string), exampleVi: nullable(string),
    savedAt: dateTime, contentVersion: integer, materialVersion: integer,
    status: { type: 'string', enum: ['NOT_STUDIED', 'LEARNING', 'NEEDS_REVIEW', 'MASTERED'] }, reviewDue: boolean }),
  VocabularyPage: page(ref('VocabularyBrowseItem')),
  ReviewedCandidate: object({ id: uuid, version: integer }),
  DuplicateReview: object({ decision: { type: 'string', enum: ['CREATE_NEW', 'DISTINCT_SENSE', 'USE_EXISTING'] },
    reviewedCandidates: array(ref('ReviewedCandidate')), existingItemId: uuid }, ['decision', 'reviewedCandidates']),
  VocabularyEdit: object({ term: string, meaningVi: string, exampleTarget: string, exampleVi: string,
    readingText: string, readingKind: { type: 'string', enum: ['IPA', 'PINYIN', 'KANA', 'HANGUL_AID'] },
    duplicateReview: ref('DuplicateReview') }, []),
  VocabularyItem: object({ itemId: uuid, environmentId: uuid, language: string, sourceLabel: nullable(string),
    term: string, meaningVi: string, exampleTarget: string, exampleVi: string, readingText: nullable(string),
    readingKind: nullable(string), partOfSpeech: nullable(string), contentVersion: integer, materialVersion: integer,
    savedAt: dateTime, status: string, reviewDue: boolean, nextDueOrdinal: nullable(decimal) }),
  StudyStart: object({ mode: { type: 'string', enum: ['FLASHCARD'] },
    sourceKind: { type: 'string', enum: ['ALL', 'COLLECTION'] }, collectionId: uuid }, ['mode', 'sourceKind']),
  ExpectedVersion: object({ expectedVersion: { type: 'integer', minimum: 1 } }),
  FlashcardAssessment: object({ rating: { type: 'string', enum: ['REMEMBERED', 'NOT_REMEMBERED'] },
    expectedVersion: { type: 'integer', minimum: 1 } }),
  StudyOption: object({ id: uuid, text: string }),
  StudyQuestion: object({ id: uuid, itemId: uuid, sequence: integer, front: string, revealed: boolean,
    version: integer, status: string, direction: { type: 'string', enum: ['TERM_TO_MEANING', 'MEANING_TO_TERM'] },
    options: array(ref('StudyOption')), selectedOptionId: nullable(uuid), correctOptionId: uuid,
    correctAnswer: string, isCorrect: boolean, back: string, readingText: nullable(string),
    exampleTarget: nullable(string), exampleVi: nullable(string) },
  ['id', 'sequence', 'front', 'revealed', 'version', 'status']),
  StudySession: object({ id: uuid, environmentId: uuid, mode: string, sourceKind: string,
    sourceCollectionId: nullable(uuid), status: string, version: integer, questions: array(ref('StudyQuestion')),
    assessedCount: integer, rememberedCount: integer, notRememberedCount: integer,
    correctCount: integer, incorrectCount: integer },
  ['id', 'environmentId', 'mode', 'sourceKind', 'sourceCollectionId', 'status', 'version', 'questions']),
  AssessmentProgress: object({ distinctItemsToday: integer, xpToday: integer, goalCompleted: boolean,
    vocabularyStatus: string, nextDueOrdinal: nullable(decimal) }),
  Assessment: object({ assessmentId: uuid, questionId: uuid, learningDayId: uuid, originalOrder: decimal,
    effectiveResult: { type: 'string', enum: ['POSITIVE', 'NEGATIVE'] }, version: integer,
    selectedOptionId: uuid, correctOptionId: uuid, correctAnswer: string, isCorrect: boolean,
    progress: ref('AssessmentProgress') },
  ['assessmentId', 'questionId', 'learningDayId', 'originalOrder', 'effectiveResult', 'version', 'progress']),
  HistoryEntry: object({ assessmentId: uuid, itemId: nullable(uuid), redacted: boolean, sessionId: uuid,
    sessionStatus: string, mode: string, learningDayId: uuid, originalOrder: decimal, acceptedAt: dateTime,
    effectiveResult: string, rating: nullable(string), materialVersion: integer }),
  HistoryPage: page(ref('HistoryEntry')),
  ProgressStatistics: object({ environmentId: uuid, range: { type: 'string', enum: ['day', 'week', 'overall'] },
    fromLearningDayId: nullable(uuid), toLearningDayId: uuid, savedItems: integer,
    distinctPracticedItems: integer, totalAttempts: integer, xpEarned: integer, completedGoalDays: integer,
    streak, dueCount: integer, vocabularyStates: vocabStates,
    flashcard: object({ remembered: integer, notRemembered: integer }),
    quiz: object({ correct: integer, incorrect: integer }),
    days: array(object({ learningDayId: uuid, ordinal: decimal, calendarLabel: string,
      distinctItems: integer, attempts: integer, xp: integer, goalCompleted: boolean })) }),
};

const operations = {
  I01: [202, 'RegistrationStart', 'RegistrationAttempt'], I03: [202, 'FlowSecret', 'Accepted'],
  I04: [200, 'OtpCheck', 'Verified'], I05: [201, 'RegistrationCompletion', 'AccountEntry'],
  I10: [201, 'SignIn', 'SessionEntry'], I11: [200, null, 'SessionContext'],
  I12: [204, null, null], I13: [204, null, null],
  E01: [200, null, 'EnvironmentList'], E02: [201, 'EnvironmentCreate', 'EnvironmentCreated'],
  E03: [200, 'EnvironmentSwitch', 'EnvironmentActive'], E04: [200, 'GoalChange', 'GoalState'],
  L01: [200, null, 'VocabularyPage'], L02: [200, null, 'CollectionPage'],
  L03: [201, 'CollectionName', 'Collection'], L04: [200, 'CollectionName', 'Collection'],
  L05: [200, 'MembershipAdd', 'MembershipResult'], L06: [204, null, null],
  V06: [200, null, 'VocabularyItem'], V07: [200, 'VocabularyEdit', 'VocabularyItem'],
  S01: [201, 'StudyStart', 'StudySession'], S02: [200, null, 'StudySession'],
  S02a: [200, 'ExpectedVersion', 'StudyQuestion'], S03: [200, 'FlashcardAssessment', 'Assessment'],
  S04: [200, 'ExpectedVersion', 'StudySession'], S05: [200, 'ExpectedVersion', 'StudySession'],
  S06: [204, null, null], S07: [200, null, 'HistoryPage'],
  P01: [200, null, 'ProgressOverview'], P02: [200, null, 'ProgressStatistics'],
};
schemas.EnvironmentList = array(ref('EnvironmentSummary'));

const parameter = (name, where, schema, required = true) => ({ name, in: where, required, schema });
const query = {
  L01: [parameter('q', 'query', string, false), parameter('sort', 'query', { type: 'string', enum: ['newest', 'oldest'] }, false),
    parameter('limit', 'query', { type: 'integer', minimum: 1, maximum: 50 }, false), parameter('cursor', 'query', string, false),
    parameter('collectionId', 'query', uuid, false), parameter('status', 'query', { type: 'string', enum: ['NOT_STUDIED', 'LEARNING', 'NEEDS_REVIEW', 'MASTERED'] }, false),
    parameter('reviewDue', 'query', boolean, false)],
  S07: [parameter('cursor', 'query', string, false), parameter('limit', 'query', { type: 'integer', minimum: 1, maximum: 50 }, false),
    parameter('fromDayOrdinal', 'query', decimal, false), parameter('toDayOrdinal', 'query', decimal, false)],
  P02: [parameter('range', 'query', { type: 'string', enum: ['day', 'week', 'overall'], default: 'day' }, false)],
};
const etagKind = { E04: 'goal', L04: 'collection', L06: 'collection', V07: 'vocabulary', S06: 'study' };
const successEtag = new Set(['E04', 'V06', 'V07']);
const unauthenticated = new Set(['I01', 'I03', 'I04', 'I05', 'I10']);
const paths = {};
for (const row of selected) {
  const definition = operations[row.id];
  if (!definition) throw new Error(`Missing operation definition for ${row.id}`);
  const [status, bodyName, responseName] = definition;
  const headers = row.headers.split(',').map((value) => value.trim().split(' ')[0]);
  const parameters = [...row.route.matchAll(/\{([A-Za-z][A-Za-z0-9]*)\}/g)]
    .map((match) => parameter(match[1], 'path', uuid));
  if (headers.includes('X')) parameters.push(parameter('X-Environment-Context-Version', 'header', positiveDecimal));
  if (headers.includes('K')) parameters.push(parameter('Idempotency-Key', 'header', { type: 'string', minLength: 1, maxLength: 200 }));
  if (headers.includes('M')) parameters.push(parameter('If-Match', 'header',
    { type: 'string', pattern: `^"${etagKind[row.id]}-[1-9][0-9]*"$` }));
  parameters.push(...(query[row.id] ?? []));
  const response = { description: status === 204 ? 'Completed, no response body' : 'Accepted local state',
    headers: { 'x-correlation-id': { schema: uuid }, 'Cache-Control': { schema: string } } };
  if (responseName) response.content = { 'application/json': { schema: ref(responseName) } };
  if (successEtag.has(row.id)) response.headers.ETag = { schema: string };
  const operation = { operationId: row.id, tags: [row.lane.startsWith('Bootstrap') ? 'Conditional local Identity' : 'Local learning'],
    description: row.lane.startsWith('Bootstrap') ? 'Development/test bootstrap only; B3/B8 secure Flutter carrier remains conditional.' :
      row.id === 'S01' ? 'Phase D local handoff permits FLASHCARD only; runtime Quiz is outside this scope.' : 'Scoped local development/test interface.',
    ...(unauthenticated.has(row.id) ? {} : { security: [{ BackendSession: [] }] }),
    ...(parameters.length ? { parameters } : {}),
    ...(bodyName ? { requestBody: { required: true, content: { 'application/json': { schema: ref(bodyName) } } } } : {}),
    responses: { [status]: response, default: { description: 'Safe application problem',
      content: { 'application/problem+json': { schema: ref('Problem') } } } } };
  (paths[row.route] ??= {})[row.method] = operation;
}

const document = { openapi: '3.0.3', info: { title: 'LINGOLENS Phase D local Backend handoff', version: 'C7.3-local',
  description: 'Selected 22 learning operations plus 8 conditional Identity bootstrap operations. Synthetic/local use only; no production or fixture AI approval.' },
  servers: [{ url: 'http://127.0.0.1:3000', description: 'Local Backend only' }], paths,
  components: { securitySchemes: { BackendSession: { type: 'http', scheme: 'bearer', description: 'Backend opaque session; not a JWT or provider token.' } }, schemas } };

const output = `${JSON.stringify(document, null, 2)}\n`;
const target = path.join(root, 'FE/docs/PHASE_C7_3_LOCAL_OPENAPI.json');
if (process.argv.includes('--write')) {
  fs.writeFileSync(target, output);
  process.stdout.write(`Wrote ${selected.length} selected OpenAPI operations\n`);
} else {
  if (!fs.existsSync(target) || fs.readFileSync(target, 'utf8') !== output)
    throw new Error('Local OpenAPI artifact is stale; run node scripts/generate-local-openapi.cjs --write');
  process.stdout.write(`Local OpenAPI artifact current: ${selected.length} operations\n`);
}
