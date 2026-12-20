const { test } = require('node:test');
const assert = require('node:assert/strict');
const { buildPlan, marker } = require('./d51-manual-seed.cjs');

const accountId = '11111111-1111-4111-8111-111111111111';
const environments = ['EN', 'ZH', 'JA', 'KO'].map((language_code, index) => ({
  language_code,
  id: `${index + 2}2222222-2222-4222-8222-222222222222`,
}));

test('D5.1 fixture supplies a second Library page in EN and isolated Study items in every language', () => {
  const first = buildPlan(accountId, environments);
  const again = buildPlan(accountId, environments);
  assert.deepEqual(first, again);
  assert.equal(first.items.filter((row) => row.language === 'EN').length, 22);
  assert.deepEqual(['ZH', 'JA', 'KO'].map((code) =>
    first.items.filter((row) => row.language === code).length), [5, 5, 5]);
  assert.equal(new Set(first.items.map((row) => row.id)).size, 37);
  assert.equal(new Set(first.collections.map((row) => row.id)).size, 4);
  for (const collection of first.collections) {
    const inCollection = first.items.filter((row) => row.collectionId === collection.id && row.inCollection);
    assert.equal(inCollection.length, 3);
    assert.ok(inCollection.every((row) => row.environmentId === collection.environmentId));
  }
  assert.equal(marker, 'D5.1_SYNTHETIC_LOCAL');
});

test('D5.1 fixture refuses an incomplete or duplicate Environment set', () => {
  assert.throws(() => buildPlan(accountId, environments.slice(0, 3)), /D51_ENVIRONMENTS/);
  assert.throws(() => buildPlan(accountId, [environments[0], environments[0], ...environments.slice(2)]), /D51_ENVIRONMENTS/);
});
