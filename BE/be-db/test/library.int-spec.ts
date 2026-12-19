import { createHash, randomUUID } from 'node:crypto';
import { loadAppConfig } from '../src/platform/config/app-config';
import { PrismaService } from '../src/platform/persistence/prisma.service';
import { AccountAccessService } from '../src/modules/identity-access/account-access.service';
import type { AuthorizedAccountActor } from '../src/modules/identity-access/actor-context';
import { EnvironmentService } from '../src/modules/learning-environment/environment.service';
import { GoalService } from '../src/modules/progress/goal.service';
import { CreateEnvironmentFlow } from '../src/flows/environment-lifecycle/create-environment.flow';
import { VocabularyReadService } from '../src/modules/vocabulary/vocabulary-read.service';
import { LibraryService } from '../src/modules/library/library.service';
import { LearningCalendarService } from '../src/modules/progress/learning-calendar.service';
import { StudyService } from '../src/modules/study/study.service';

describe('C2 Library application interface with real PostgreSQL', () => {
  let prisma: PrismaService;
  let environments: EnvironmentService;
  let flow: CreateEnvironmentFlow;
  let library: LibraryService;
  const accountIds: string[] = [];

  async function actor(): Promise<AuthorizedAccountActor> {
    const accountId = randomUUID();
    accountIds.push(accountId);
    await prisma.account.create({
      data: {
        id: accountId,
        contactEmail: `${accountId}@example.test`,
        contactEmailVerifiedAt: new Date(),
        status: 'ACTIVE',
      },
    });
    return { accountId } as AuthorizedAccountActor;
  }

  async function firstEnvironment(
    owner: AuthorizedAccountActor,
    language: 'EN' | 'ZH' = 'EN',
  ) {
    return flow.create(owner, {
      language,
      goal: 5,
      confirmedLearningZone: 'UTC',
      requestKey: randomUUID(),
    });
  }

  async function savedItem(
    owner: AuthorizedAccountActor,
    environmentId: string,
    term: string,
  ) {
    return prisma.vocabularyItem.create({
      data: {
        accountId: owner.accountId,
        environmentId,
        term,
        termKey: term.toLowerCase(),
        meaningVi: 'nghĩa thử nghiệm',
        exampleTarget: `Example ${term}`,
        exampleVi: 'Ví dụ thử nghiệm',
      },
    });
  }

  beforeAll(async () => {
    prisma = new PrismaService(loadAppConfig(process.env));
    await prisma.$connect();
    const access = new AccountAccessService();
    environments = new EnvironmentService(prisma, access);
    flow = new CreateEnvironmentFlow(
      prisma,
      access,
      environments,
      new GoalService(),
    );
    library = new LibraryService(
      prisma,
      environments,
      new VocabularyReadService(prisma, environments),
      new LearningCalendarService(prisma, access, () => new Date()),
      new StudyService(prisma, environments),
    );
  });

  afterAll(async () => {
    await prisma.$transaction(async (tx) => {
      const owned = { in: accountIds };
      await tx.studyOption.deleteMany({ where: { question: { session: { accountId: owned } } } });
      await tx.studyQuestion.deleteMany({ where: { session: { accountId: owned } } });
      await tx.studySession.deleteMany({ where: { accountId: owned } });
      await tx.collectionMembership.deleteMany({ where: { collection: { accountId: owned } } });
      await tx.collection.deleteMany({ where: { accountId: owned } });
      await tx.vocabularyItem.deleteMany({ where: { accountId: owned } });
      await tx.operationReceipt.deleteMany({ where: { scopeId: owned } });
      await tx.environmentGoal.deleteMany({ where: { environment: { accountId: owned } } });
      await tx.activeEnvironment.deleteMany({ where: { accountId: owned } });
      await tx.learningDay.deleteMany({ where: { accountId: owned } });
      await tx.learningCalendar.deleteMany({ where: { accountId: owned } });
      await tx.learningEnvironment.deleteMany({ where: { accountId: owned } });
      await tx.authSession.deleteMany({ where: { accountId: owned } });
      await tx.account.deleteMany({ where: { id: owned } });
    });
    await prisma.$disconnect();
  });

  it('creates an empty collection, prevents equivalent live names and keeps environments separate', async () => {
    const owner = await actor();
    const first = await firstEnvironment(owner);
    const created = await library.createCollection(
      owner,
      first.id,
      1n,
      '  Straße  ',
    );
    expect(created).toMatchObject({ name: 'Straße', version: 1, itemCount: 0 });
    await expect(
      library.createCollection(owner, first.id, 1n, 'STRASSE'),
    ).rejects.toMatchObject({ code: 'COLLECTION_NAME_EXISTS' });
    const second = await flow.create(owner, {
      language: 'ZH',
      goal: 10,
      requestKey: randomUUID(),
    });
    await expect(
      library.createCollection(owner, second.id, 1n, 'Straße'),
    ).rejects.toMatchObject({ code: 'CONTEXT_CONFLICT' });
    await environments.switchActive(owner, second.id, 1n);
    expect(
      await library.createCollection(owner, second.id, 2n, 'Straße'),
    ).toMatchObject({ name: 'Straße' });
    expect(
      await prisma.collection.count({
        where: { accountId: owner.accountId, deletedAt: null },
      }),
    ).toBe(2);
  });

  it('renames with version checks without changing its identity or memberships', async () => {
    const owner = await actor();
    const env = await firstEnvironment(owner);
    const created = await library.createCollection(
      owner,
      env.id,
      1n,
      'Học mới',
    );
    const renamed = await library.renameCollection(
      owner,
      env.id,
      1n,
      created.id,
      1,
      'Ôn tập',
    );
    expect(renamed).toMatchObject({
      id: created.id,
      name: 'Ôn tập',
      version: 2,
    });
    await expect(
      library.renameCollection(owner, env.id, 1n, created.id, 1, 'Cũ'),
    ).rejects.toMatchObject({ code: 'VERSION_CONFLICT' });
    expect(
      (await prisma.collection.findUnique({ where: { id: created.id } }))?.name,
    ).toBe('Ôn tập');
  });

  it('L07 removes the Collection and its memberships while saved Vocabulary remains', async () => {
    const owner = await actor();
    const env = await firstEnvironment(owner);
    const item = await savedItem(owner, env.id, 'cup');
    const group = await library.createCollection(owner, env.id, 1n, 'Household');
    await prisma.collectionMembership.create({ data: { collectionId: group.id, vocabularyItemId: item.id, environmentId: env.id } });
    await library.deleteCollection(owner, env.id, 1n, group.id, 1);
    expect(await prisma.collection.findUnique({ where: { id: group.id } })).toBeNull();
    expect(await prisma.collectionMembership.count({ where: { collectionId: group.id } })).toBe(0);
    expect(await prisma.vocabularyItem.findUnique({ where: { id: item.id } })).toMatchObject({ term: 'cup' });
    const now = new Date();
    const session = await prisma.authSession.create({ data: { accountId: owner.accountId, secretDigest: createHash('sha256').update(randomUUID()).digest('hex'), issuedAt: now, lastUserActivityAt: now, absoluteExpiresAt: new Date(now.getTime() + 7 * 86_400_000), idleSeconds: 86_400, rememberMe: false } });
    await expect(prisma.studySession.create({ data: { accountId: owner.accountId, environmentId: env.id, originSessionId: session.id,
      contextVersion: 1n, mode: 'FLASHCARD', sourceKind: 'COLLECTION', sourceCollectionId: group.id, status: 'ACTIVE' } })).rejects.toThrow();
  });

  it('L07 rejects stale context/version and prevents concurrent duplicate deletion', async () => {
    const owner = await actor(); const env = await firstEnvironment(owner);
    const group = await library.createCollection(owner, env.id, 1n, 'Household');
    await expect(library.deleteCollection(owner, env.id, 2n, group.id, 1)).rejects.toMatchObject({ code: 'CONTEXT_CONFLICT' });
    await expect(library.deleteCollection(owner, env.id, 1n, group.id, 2)).rejects.toMatchObject({ code: 'VERSION_CONFLICT' });
    const results = await Promise.allSettled([library.deleteCollection(owner, env.id, 1n, group.id, 1), library.deleteCollection(owner, env.id, 1n, group.id, 1)]);
    expect(results.filter((result) => result.status === 'fulfilled')).toHaveLength(1);
    expect(results.filter((result) => result.status === 'rejected')).toHaveLength(1);
    expect(await prisma.collection.count({ where: { id: group.id } })).toBe(0);
  });

  it('L07 invalidates unanswered sourced Study without redacting live Vocabulary snapshots', async () => {
    const owner = await actor();
    const env = await firstEnvironment(owner);
    const item = await savedItem(owner, env.id, 'cup');
    const group = await library.createCollection(owner, env.id, 1n, 'Household');
    await prisma.collectionMembership.create({ data: { collectionId: group.id, vocabularyItemId: item.id, environmentId: env.id } });
    const now = new Date();
    const session = await prisma.authSession.create({ data: { accountId: owner.accountId, secretDigest: createHash('sha256').update(randomUUID()).digest('hex'), issuedAt: now, lastUserActivityAt: now, absoluteExpiresAt: new Date(now.getTime() + 7 * 86_400_000), idleSeconds: 86_400, rememberMe: false } });
    const study = await prisma.studySession.create({ data: { accountId: owner.accountId, environmentId: env.id, originSessionId: session.id, contextVersion: 1n, mode: 'FLASHCARD', sourceKind: 'COLLECTION', sourceCollectionId: group.id, status: 'ACTIVE' } });
    const question = await prisma.studyQuestion.create({ data: { environmentId: env.id, sessionId: study.id, vocabularyItemId: item.id, itemMaterialVersion: 1, sequence: 1, front: 'cup', back: 'cốc' } });
    await library.deleteCollection(owner, env.id, 1n, group.id, 1);
    expect(await prisma.studySession.findUniqueOrThrow({ where: { id: study.id } })).toMatchObject({ status: 'INVALID' });
    expect(await prisma.studyQuestion.findUniqueOrThrow({ where: { id: question.id } })).toMatchObject({ status: 'INVALID', front: 'cup', back: 'cốc' });
    expect(await prisma.vocabularyItem.findUnique({ where: { id: item.id } })).toMatchObject({ term: 'cup' });
  });

  it('adds saved items atomically and never crosses an environment or duplicates a membership', async () => {
    const owner = await actor();
    const other = await actor();
    const env = await firstEnvironment(owner);
    const foreign = await firstEnvironment(other);
    const group = await library.createCollection(owner, env.id, 1n, 'Đồ vật');
    const one = await savedItem(owner, env.id, 'cup');
    const two = await savedItem(owner, env.id, 'book');
    const wrong = await savedItem(other, foreign.id, 'lamp');
    await expect(
      library.addItems(owner, env.id, 1n, group.id, 1, [one.id, wrong.id]),
    ).rejects.toThrow();
    expect(
      await prisma.collectionMembership.count({
        where: { collectionId: group.id },
      }),
    ).toBe(0);
    const accepted = await library.addItems(owner, env.id, 1n, group.id, 1, [
      one.id,
      two.id,
      one.id,
    ]);
    expect(accepted).toMatchObject({ id: group.id, version: 2, itemCount: 2 });
    expect(
      await library.addItems(owner, env.id, 1n, group.id, 2, [one.id]),
    ).toMatchObject({ version: 2, itemCount: 2 });
    expect(
      await prisma.collectionMembership.count({
        where: { collectionId: group.id },
      }),
    ).toBe(2);
  });

  it('removes only Collection membership, leaving the vocabulary item intact', async () => {
    const owner = await actor();
    const env = await firstEnvironment(owner);
    const group = await library.createCollection(owner, env.id, 1n, 'Đồ vật');
    const item = await savedItem(owner, env.id, 'cup');
    await library.addItems(owner, env.id, 1n, group.id, 1, [item.id]);
    expect(
      await library.removeItem(owner, env.id, 1n, group.id, 2, item.id),
    ).toMatchObject({ version: 3, itemCount: 0 });
    expect(
      await prisma.vocabularyItem.findUnique({ where: { id: item.id } }),
    ).not.toBeNull();
    expect(
      await prisma.collectionMembership.count({
        where: { collectionId: group.id },
      }),
    ).toBe(0);
  });

  it('lists only live Collections in the active owned environment with membership counts', async () => {
    const owner = await actor();
    const other = await actor();
    const env = await firstEnvironment(owner);
    const foreign = await firstEnvironment(other);
    const group = await library.createCollection(owner, env.id, 1n, 'Từ mới');
    const item = await savedItem(owner, env.id, 'cup');
    await library.addItems(owner, env.id, 1n, group.id, 1, [item.id]);
    await library.createCollection(other, foreign.id, 1n, 'Bí mật');
    expect(await library.listCollections(owner, env.id, 1n)).toEqual([
      expect.objectContaining({ id: group.id, itemCount: 1 }),
    ]);
    await expect(
      library.listCollections(other, env.id, 1n),
    ).rejects.toMatchObject({ code: 'CONTEXT_CONFLICT' });
  });

  it('searches saved term, Vietnamese meaning and reading with stable scoped cursor pages', async () => {
    const owner = await actor();
    const env = await firstEnvironment(owner);
    const first = await savedItem(owner, env.id, 'cup');
    await prisma.vocabularyItem.update({
      where: { id: first.id },
      data: {
        readingText: 'kʌp',
        meaningVi: 'cái cốc',
        savedAt: new Date('2026-01-01T00:00:00Z'),
      },
    });
    const second = await savedItem(owner, env.id, 'mug');
    await prisma.vocabularyItem.update({
      where: { id: second.id },
      data: {
        meaningVi: 'cốc có quai',
        savedAt: new Date('2026-01-02T00:00:00Z'),
      },
    });
    const third = await savedItem(owner, env.id, 'book');
    await prisma.vocabularyItem.update({
      where: { id: third.id },
      data: { readingText: 'bʊk', savedAt: new Date('2026-01-03T00:00:00Z') },
    });
    const page = await library.browseVocabulary(owner, env.id, 1n, {
      sort: 'newest',
      limit: 2,
    });
    expect(page.items.map((item) => item.id)).toEqual([third.id, second.id]);
    expect(page.hasMore).toBe(true);
    const next = await library.browseVocabulary(owner, env.id, 1n, {
      sort: 'newest',
      limit: 2,
      cursor: page.nextCursor!,
    });
    expect(next.items.map((item) => item.id)).toEqual([first.id]);
    expect(
      (
        await library.browseVocabulary(owner, env.id, 1n, { query: 'CỐC' })
      ).items.map((item) => item.id),
    ).toEqual([second.id, first.id]);
    expect(
      (
        await library.browseVocabulary(owner, env.id, 1n, { query: 'kʌp' })
      ).items.map((item) => item.id),
    ).toEqual([first.id]);
    await expect(
      library.browseVocabulary(owner, env.id, 1n, {
        sort: 'oldest',
        cursor: page.nextCursor!,
      }),
    ).rejects.toMatchObject({ code: 'CURSOR_INVALID' });
    await expect(
      library.browseVocabulary(owner, env.id, 1n, {
        sort: 'newest',
        cursor: page.nextCursor! + 'x',
      }),
    ).rejects.toMatchObject({ code: 'CURSOR_INVALID' });
  });

  it('keeps the 50-Collection limit under concurrent create requests', async () => {
    const owner = await actor();
    const env = await firstEnvironment(owner);
    await prisma.collection.createMany({
      data: Array.from({ length: 49 }, (_, index) => ({
        accountId: owner.accountId,
        environmentId: env.id,
        name: `Tập ${index}`,
        nameKey: `tập ${index}`,
      })),
    });
    const results = await Promise.allSettled([
      library.createCollection(owner, env.id, 1n, 'Tập mới A'),
      library.createCollection(owner, env.id, 1n, 'Tập mới B'),
    ]);
    expect(
      results.filter((result) => result.status === 'fulfilled'),
    ).toHaveLength(1);
    expect(
      results.filter((result) => result.status === 'rejected'),
    ).toHaveLength(1);
    expect(
      await prisma.collection.count({
        where: { environmentId: env.id, deletedAt: null },
      }),
    ).toBe(50);
  });

  it('enforces live-name uniqueness and same-owner/item/environment foreign keys in PostgreSQL', async () => {
    const owner = await actor();
    const other = await actor();
    const env = await firstEnvironment(owner);
    const foreign = await firstEnvironment(other);
    const group = await library.createCollection(owner, env.id, 1n, 'Ánh');
    const item = await savedItem(owner, env.id, 'cup');
    const foreignItem = await savedItem(other, foreign.id, 'book');
    await expect(
      prisma.collection.create({
        data: {
          accountId: owner.accountId,
          environmentId: env.id,
          name: 'ÁNH',
          nameKey: 'ánh',
        },
      }),
    ).rejects.toThrow();
    await expect(
      prisma.collection.create({
        data: {
          accountId: other.accountId,
          environmentId: env.id,
          name: 'Sai chủ',
          nameKey: 'sai chủ',
        },
      }),
    ).rejects.toThrow();
    await expect(
      prisma.collectionMembership.create({
        data: {
          collectionId: group.id,
          vocabularyItemId: foreignItem.id,
          environmentId: env.id,
        },
      }),
    ).rejects.toThrow();
    await prisma.collectionMembership.create({
      data: {
        collectionId: group.id,
        vocabularyItemId: item.id,
        environmentId: env.id,
      },
    });
    await expect(
      prisma.collectionMembership.create({
        data: {
          collectionId: group.id,
          vocabularyItemId: item.id,
          environmentId: env.id,
        },
      }),
    ).rejects.toThrow();
  });

  it('searches saved Pinyin, Kana and Hangul without dropping tone marks or reusing another context', async () => {
    const owner = await actor();
    const zh = await firstEnvironment(owner, 'ZH');
    const zhItem = await prisma.vocabularyItem.create({
      data: {
        accountId: owner.accountId,
        environmentId: zh.id,
        term: '杯子',
        termKey: '杯子',
        readingText: 'bēizi',
        readingKind: 'PINYIN',
        meaningVi: 'cái cốc',
        exampleTarget: '这是一个杯子。',
        exampleVi: 'Đây là một cái cốc.',
      },
    });
    expect(
      (
        await library.browseVocabulary(owner, zh.id, 1n, { query: 'BĒI' })
      ).items.map((item) => item.id),
    ).toEqual([zhItem.id]);
    expect(
      (await library.browseVocabulary(owner, zh.id, 1n, { query: 'bei' }))
        .items,
    ).toEqual([]);
    const ja = await flow.create(owner, {
      language: 'JA',
      goal: 5,
      requestKey: randomUUID(),
    });
    await environments.switchActive(owner, ja.id, 1n);
    const jaItem = await prisma.vocabularyItem.create({
      data: {
        accountId: owner.accountId,
        environmentId: ja.id,
        term: 'コップ',
        termKey: 'コップ',
        readingText: 'こっぷ',
        readingKind: 'KANA',
        meaningVi: 'cái cốc',
        exampleTarget: 'これはコップです。',
        exampleVi: 'Đây là một cái cốc.',
      },
    });
    expect(
      (
        await library.browseVocabulary(owner, ja.id, 2n, { query: 'こっぷ' })
      ).items.map((item) => item.id),
    ).toEqual([jaItem.id]);
    await expect(
      library.browseVocabulary(owner, zh.id, 1n, { query: 'bēi' }),
    ).rejects.toMatchObject({ code: 'CONTEXT_CONFLICT' });
    const ko = await flow.create(owner, {
      language: 'KO',
      goal: 5,
      requestKey: randomUUID(),
    });
    await environments.switchActive(owner, ko.id, 2n);
    const koItem = await prisma.vocabularyItem.create({
      data: {
        accountId: owner.accountId,
        environmentId: ko.id,
        term: '컵',
        termKey: '컵',
        meaningVi: 'cái cốc',
        exampleTarget: '이것은 컵입니다.',
        exampleVi: 'Đây là một cái cốc.',
      },
    });
    expect(
      (
        await library.browseVocabulary(owner, ko.id, 3n, { query: '컵' })
      ).items.map((item) => item.id),
    ).toEqual([koItem.id]);
  });

  it('accepts a multi-Collection membership batch atomically', async () => {
    const owner = await actor();
    const env = await firstEnvironment(owner);
    const one = await library.createCollection(owner, env.id, 1n, 'Một');
    const two = await library.createCollection(owner, env.id, 1n, 'Hai');
    const item = await savedItem(owner, env.id, 'cup');
    await expect(
      library.addMemberships(owner, env.id, 1n, [
        { collectionId: one.id, itemId: item.id, expectedVersion: 1 },
        { collectionId: two.id, itemId: randomUUID(), expectedVersion: 1 },
      ]),
    ).rejects.toThrow();
    expect(
      await prisma.collectionMembership.count({
        where: { environmentId: env.id },
      }),
    ).toBe(0);
    const accepted = await library.addMemberships(owner, env.id, 1n, [
      { collectionId: one.id, itemId: item.id, expectedVersion: 1 },
      { collectionId: two.id, itemId: item.id, expectedVersion: 1 },
    ]);
    expect(accepted).toEqual(
      expect.arrayContaining([
        expect.objectContaining({ id: one.id, itemCount: 1, version: 2 }),
        expect.objectContaining({ id: two.id, itemCount: 1, version: 2 }),
      ]),
    );
    expect(
      await prisma.collectionMembership.count({
        where: { environmentId: env.id },
      }),
    ).toBe(2);
  });

  it('rejects an audio reference without the matching current content version', async () => {
    const owner = await actor();
    const env = await firstEnvironment(owner);
    const base = {
      accountId: owner.accountId,
      environmentId: env.id,
      term: 'cup',
      termKey: 'cup',
      meaningVi: 'cái cốc',
      exampleTarget: 'A cup.',
      exampleVi: 'Một cái cốc.',
    };
    await expect(
      prisma.vocabularyItem.create({
        data: {
          ...base,
          audioObjectKey: 'private/audio',
          audioContentVersion: null,
        },
      }),
    ).rejects.toThrow();
    await expect(
      prisma.vocabularyItem.create({
        data: {
          ...base,
          audioObjectKey: 'private/audio',
          audioContentVersion: 2,
        },
      }),
    ).rejects.toThrow();
    expect(
      await prisma.vocabularyItem.create({
        data: {
          ...base,
          audioObjectKey: 'private/audio',
          audioContentVersion: 1,
        },
      }),
    ).toMatchObject({ contentVersion: 1, audioContentVersion: 1 });
  });

  it('shows same-form duplicate candidates without merging distinct meanings', async () => {
    const owner = await actor();
    const env = await firstEnvironment(owner);
    const words = new VocabularyReadService(prisma, environments);
    const first = await savedItem(owner, env.id, 'Cup');
    const second = await savedItem(owner, env.id, 'cup');
    await prisma.vocabularyItem.update({
      where: { id: first.id },
      data: { termKey: 'cup', meaningVi: 'cái cốc' },
    });
    await prisma.vocabularyItem.update({
      where: { id: second.id },
      data: { termKey: 'cup', meaningVi: 'phần thưởng cúp' },
    });
    const candidates = await words.findDuplicateCandidates(
      owner,
      env.id,
      1n,
      'CUP',
    );
    expect(new Set(candidates.map((item) => item.id))).toEqual(
      new Set([first.id, second.id]),
    );
    expect(new Set(candidates.map((item) => item.meaningVi))).toEqual(
      new Set(['cái cốc', 'phần thưởng cúp']),
    );
    expect(
      await prisma.vocabularyItem.count({ where: { environmentId: env.id } }),
    ).toBe(2);
  });
});
