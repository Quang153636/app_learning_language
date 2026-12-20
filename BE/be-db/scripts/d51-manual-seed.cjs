// Local D5.1 fixture only. Run through with-db.cjs dev; never creates an Account or session.
const { createHash } = require('node:crypto');
const { Client } = require('pg');

const marker = 'D5.1_SYNTHETIC_LOCAL';
const vocabulary = {
  EN: [
    ['apple', 'táo'], ['book', 'sách'], ['cup', 'cốc'], ['lamp', 'đèn'],
    ['chair', 'ghế'], ['table', 'bàn'], ['window', 'cửa sổ'], ['door', 'cửa'],
    ['bag', 'túi'], ['phone', 'điện thoại'], ['pen', 'bút mực'],
    ['pencil', 'bút chì'], ['flower', 'hoa'], ['tree', 'cây'],
    ['water', 'nước'], ['bread', 'bánh mì'], ['house', 'ngôi nhà'],
    ['car', 'ô tô'], ['bicycle', 'xe đạp'], ['cat', 'mèo'], ['dog', 'chó'],
    ['ball', 'quả bóng'],
  ],
  ZH: [['书', 'sách'], ['水', 'nước'], ['猫', 'mèo'], ['家', 'nhà'], ['山', 'núi']],
  JA: [['本', 'sách'], ['水', 'nước'], ['猫', 'mèo'], ['家', 'nhà'], ['山', 'núi']],
  KO: [['책', 'sách'], ['물', 'nước'], ['고양이', 'mèo'], ['집', 'nhà'], ['산', 'núi']],
};

function stableUuid(value) {
  const hex = createHash('sha256').update(value).digest('hex');
  return `${hex.slice(0, 8)}-${hex.slice(8, 12)}-4${hex.slice(13, 16)}-8${hex.slice(17, 20)}-${hex.slice(20, 32)}`;
}

function buildPlan(accountId, environments) {
  const byLanguage = new Map(environments.map((row) => [row.language_code, row.id]));
  if (environments.length !== 4 || byLanguage.size !== 4 ||
      ['EN', 'ZH', 'JA', 'KO'].some((code) => !byLanguage.has(code))) {
    throw new Error('D51_ENVIRONMENTS_NOT_EXACTLY_EN_ZH_JA_KO');
  }
  const items = [];
  const collections = [];
  for (const [language, entries] of Object.entries(vocabulary)) {
    const environmentId = byLanguage.get(language);
    const collectionId = stableUuid(`D5.1:${accountId}:${environmentId}:collection`);
    collections.push({ id: collectionId, environmentId, language,
      name: `D5.1 ${language} đồ vật`, nameKey: `d5.1-${language.toLowerCase()}-do-vat` });
    for (const [index, [term, meaningVi]] of entries.entries()) {
      const exampleTarget = language === 'EN' ? `I see ${term}.` :
        language === 'ZH' ? `这是${term}。` : language === 'JA' ? `これは${term}です。` : `이것은 ${term}입니다.`;
      items.push({
        id: stableUuid(`D5.1:${accountId}:${environmentId}:item:${index}:${term}`),
        accountId, environmentId, language, term, termKey: term.toLowerCase(),
        meaningVi, exampleTarget, exampleVi: `Tôi thấy ${meaningVi}.`,
        collectionId, inCollection: index < 3, index,
      });
    }
  }
  return { items, collections };
}

function assertLocalDev() {
  const url = new URL(process.env.DATABASE_URL || 'postgres://invalid');
  if (process.env.APP_ENV !== 'development' || url.hostname !== '127.0.0.1' ||
      url.port !== '55432' || url.pathname !== '/lingolens_dev' ||
      url.username !== 'dev_user' || !url.password) throw new Error('D51_LOCAL_DEV_ONLY');
}

async function requireOwner(client) {
  const accounts = await client.query(
    "SELECT id FROM account WHERE status = 'ACTIVE' AND inaccessible_at IS NULL FOR UPDATE",
  );
  if (accounts.rows.length !== 1) throw new Error('D51_EXPECTED_ONE_APPROVED_ACCOUNT');
  const accountId = accounts.rows[0].id;
  const environments = await client.query(
    'SELECT id, language_code FROM learning_environment WHERE account_id = $1 AND inaccessible_at IS NULL FOR UPDATE',
    [accountId],
  );
  return { accountId, plan: buildPlan(accountId, environments.rows) };
}

async function assertNoHistoricalReuse(client, missingIds, missingCollectionIds) {
  if (!missingIds.length && !missingCollectionIds.length) return;
  const history = await client.query(`
    SELECT EXISTS(SELECT 1 FROM study_question WHERE vocabulary_item_id = ANY($1::uuid[]))
      OR EXISTS(SELECT 1 FROM study_option WHERE source_item_id = ANY($1::uuid[]))
      OR EXISTS(SELECT 1 FROM daily_item_credit WHERE vocabulary_item_id = ANY($1::uuid[]))
      OR EXISTS(SELECT 1 FROM study_session WHERE source_collection_id = ANY($2::uuid[])) AS found`,
    [missingIds, missingCollectionIds],
  );
  if (history.rows[0].found) throw new Error('D51_HISTORY_REUSES_SEED_ID');
}

async function inspect(client, accountId, plan) {
  const ids = plan.items.map((item) => item.id);
  const collectionIds = plan.collections.map((item) => item.id);
  const existingItems = await client.query(
    'SELECT id, account_id, environment_id, source_label FROM vocabulary_item WHERE id = ANY($1::uuid[]) FOR UPDATE',
    [ids],
  );
  const existingCollections = await client.query(
    'SELECT id, account_id, environment_id FROM collection WHERE id = ANY($1::uuid[]) FOR UPDATE',
    [collectionIds],
  );
  const itemById = new Map(plan.items.map((row) => [row.id, row]));
  const collectionById = new Map(plan.collections.map((row) => [row.id, row]));
  for (const row of existingItems.rows) {
    const expected = itemById.get(row.id);
    if (!expected || row.account_id !== accountId ||
        row.environment_id !== expected.environmentId || row.source_label !== marker)
      throw new Error('D51_ITEM_ID_COLLISION');
  }
  for (const row of existingCollections.rows) {
    const expected = collectionById.get(row.id);
    if (!expected || row.account_id !== accountId || row.environment_id !== expected.environmentId)
      throw new Error('D51_COLLECTION_ID_COLLISION');
  }
  const existingItemIds = new Set(existingItems.rows.map((row) => row.id));
  const existingCollectionIds = new Set(existingCollections.rows.map((row) => row.id));
  await assertNoHistoricalReuse(client, ids.filter((id) => !existingItemIds.has(id)),
    collectionIds.filter((id) => !existingCollectionIds.has(id)));
  return { existingItemIds, existingCollectionIds };
}

async function apply(client, accountId, plan, previous) {
  let createdItems = 0; let createdCollections = 0; let createdMemberships = 0;
  for (const row of plan.items) {
    if (previous.existingItemIds.has(row.id)) continue;
    const savedAt = new Date(Date.now() - (plan.items.length - row.index) * 60_000);
    const result = await client.query(`INSERT INTO vocabulary_item
      (id, account_id, environment_id, term, term_key, meaning_vi, example_target, example_vi, source_label, saved_at, updated_at)
      VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,now()) ON CONFLICT (id) DO NOTHING`,
    [row.id, accountId, row.environmentId, row.term, row.termKey, row.meaningVi,
      row.exampleTarget, row.exampleVi, marker, savedAt]);
    if (result.rowCount !== 1) throw new Error('D51_ITEM_CONCURRENT_COLLISION');
    createdItems++;
  }
  for (const row of plan.collections) {
    if (previous.existingCollectionIds.has(row.id)) continue;
    const result = await client.query(`INSERT INTO collection (id, account_id, environment_id, name, name_key, updated_at)
      VALUES ($1,$2,$3,$4,$5,now()) ON CONFLICT (id) DO NOTHING`,
    [row.id, accountId, row.environmentId, row.name, row.nameKey]);
    if (result.rowCount !== 1) throw new Error('D51_COLLECTION_CONCURRENT_COLLISION');
    createdCollections++;
    for (const item of plan.items.filter((item) => item.collectionId === row.id && item.inCollection)) {
      const membership = await client.query(`INSERT INTO collection_membership
        (collection_id, vocabulary_item_id, environment_id) VALUES ($1,$2,$3)
        ON CONFLICT DO NOTHING`, [row.id, item.id, row.environmentId]);
      if (membership.rowCount !== 1) throw new Error('D51_MEMBERSHIP_COLLISION');
      createdMemberships++;
    }
  }
  return { createdItems, createdCollections, createdMemberships };
}

async function cleanup(client, accountId, plan, previous) {
  const ids = [...previous.existingItemIds];
  const collectionIds = [...previous.existingCollectionIds];
  if (!ids.length && !collectionIds.length) return { removedItems: 0, removedCollections: 0 };
  const unsafe = await client.query(`SELECT
    EXISTS(SELECT 1 FROM study_question WHERE vocabulary_item_id = ANY($1::uuid[]))
    OR EXISTS(SELECT 1 FROM study_option WHERE source_item_id = ANY($1::uuid[]))
    OR EXISTS(SELECT 1 FROM daily_item_credit WHERE vocabulary_item_id = ANY($1::uuid[]))
    OR EXISTS(SELECT 1 FROM vocabulary_progress WHERE vocabulary_item_id = ANY($1::uuid[]))
    OR EXISTS(SELECT 1 FROM study_session WHERE source_collection_id = ANY($2::uuid[]))
    OR EXISTS(SELECT 1 FROM collection_membership WHERE collection_id = ANY($2::uuid[])
      AND NOT (vocabulary_item_id = ANY($1::uuid[]))) AS found`, [ids, collectionIds]);
  if (unsafe.rows[0].found) throw new Error('D51_CLEANUP_NEEDS_APPROVED_V08_LIFECYCLE');
  await client.query('DELETE FROM collection_membership WHERE vocabulary_item_id = ANY($1::uuid[]) OR collection_id = ANY($2::uuid[])', [ids, collectionIds]);
  const removedCollections = (await client.query('DELETE FROM collection WHERE account_id = $1 AND id = ANY($2::uuid[])', [accountId, collectionIds])).rowCount;
  const removedItems = (await client.query('DELETE FROM vocabulary_item WHERE account_id = $1 AND id = ANY($2::uuid[]) AND source_label = $3', [accountId, ids, marker])).rowCount;
  if (removedCollections !== collectionIds.length || removedItems !== ids.length)
    throw new Error('D51_CLEANUP_INCOMPLETE');
  return { removedItems, removedCollections };
}

async function main() {
  assertLocalDev();
  const mode = process.argv[2] || 'plan';
  if (!['plan', 'apply', 'cleanup'].includes(mode)) throw new Error('D51_MODE_INVALID');
  if (mode !== 'plan' && process.argv[3] !== '--approved-account=d5-test-01')
    throw new Error('D51_OWNER_CONFIRMATION_REQUIRED');
  const client = new Client({ connectionString: process.env.DATABASE_URL });
  await client.connect();
  try {
    await client.query('BEGIN ISOLATION LEVEL SERIALIZABLE');
    await client.query("SELECT pg_advisory_xact_lock(hashtext('D5.1 local manual seed'))");
    const { accountId, plan } = await requireOwner(client);
    const previous = await inspect(client, accountId, plan);
    let effect = {};
    if (mode === 'apply') effect = await apply(client, accountId, plan, previous);
    if (mode === 'cleanup') effect = await cleanup(client, accountId, plan, previous);
    if (mode === 'plan') await client.query('ROLLBACK');
    else await client.query('COMMIT');
    console.log(JSON.stringify({ mode, alias: 'd5-test-01', plannedByLanguage: {
      EN: vocabulary.EN.length, ZH: vocabulary.ZH.length, JA: vocabulary.JA.length, KO: vocabulary.KO.length,
    }, existingSeedItems: previous.existingItemIds.size,
    existingSeedCollections: previous.existingCollectionIds.size, ...effect }));
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally { await client.end(); }
}

if (require.main === module) main().catch((error) => {
  console.error(error.message);
  process.exitCode = 1;
});
module.exports = { buildPlan, stableUuid, marker };
