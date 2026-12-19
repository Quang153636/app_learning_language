import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../platform/persistence/prisma.service';
import { EnvironmentService } from '../learning-environment/environment.service';
import { VocabularyReadService } from '../vocabulary/vocabulary-read.service';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';
import { LibraryError } from './library.error';
import { collectionName } from './domain/collection-name';
import type { VocabularyLibrarySnapshot } from '../vocabulary/vocabulary-read.service';
import { createHmac, timingSafeEqual } from 'node:crypto';
import { foldText17 } from '../../platform/text/unicode17';
import { LearningCalendarService } from '../progress/learning-calendar.service';
import { StudyService } from '../study/study.service';

export type LibraryVocabularyStatus =
  'NOT_STUDIED' | 'LEARNING' | 'NEEDS_REVIEW' | 'MASTERED';
export interface ProgressVocabularySnapshot extends VocabularyLibrarySnapshot {
  status: LibraryVocabularyStatus;
  reviewDue: boolean;
  dueOrdinal: bigint | null;
}

export interface CollectionSummary {
  id: string;
  name: string;
  version: number;
  itemCount: number;
}
export interface VocabularyBrowseOptions {
  query?: string;
  collectionId?: string;
  sort?: 'newest' | 'oldest';
  limit?: number;
  cursor?: string;
  status?: LibraryVocabularyStatus;
  reviewDue?: boolean;
}
export interface VocabularyBrowsePage {
  items: ProgressVocabularySnapshot[];
  nextCursor: string | null;
  hasMore: boolean;
}
export interface MembershipIntent {
  collectionId: string;
  itemId: string;
  expectedVersion: number;
}

@Injectable()
export class LibraryService {
  // Domain-separated from Auth's HMAC uses; stable across local instances/restarts.
  private readonly cursorKey = (() => {
    const key = process.env.AUTH_HMAC_KEY;
    if (!key || !/^[0-9a-f]{64}$/iu.test(key))
      throw new Error('LIBRARY_CURSOR_CONFIGURATION_INVALID');
    return createHmac('sha256', Buffer.from(key, 'hex'))
      .update('LINGOLENS_LIBRARY_CURSOR_V1')
      .digest();
  })();
  constructor(
    private readonly prisma: PrismaService,
    private readonly environments: EnvironmentService,
    private readonly vocabulary: VocabularyReadService,
    private readonly calendar: LearningCalendarService,
    private readonly study: StudyService,
  ) {}

  async deleteCollection(actor: AuthorizedAccountActor, environmentId: string, contextVersion: bigint, collectionId: string, expectedVersion: number): Promise<void> {
    await this.prisma.$transaction(async (tx) => {
      await this.environments.assertActiveContextInTransaction(tx, actor, environmentId, contextVersion);
      const row = await tx.collection.findFirst({ where: { id: collectionId, accountId: actor.accountId, environmentId, deletedAt: null } });
      if (!row) throw new LibraryError('COLLECTION_UNAVAILABLE');
      if (row.version !== expectedVersion) throw new LibraryError('VERSION_CONFLICT');
      await this.study.lockSourceInTransaction(tx, environmentId);
      await tx.$queryRaw`SELECT id FROM collection WHERE id = ${collectionId}::uuid FOR UPDATE`;
      await this.study.invalidateCollectionInTransaction(tx, environmentId, collectionId);
      const changed = await tx.collection.updateMany({ where: { id: collectionId, accountId: actor.accountId, environmentId, version: expectedVersion, deletedAt: null }, data: { deletedAt: new Date(), version: { increment: 1 } } });
      if (changed.count !== 1) throw new LibraryError('VERSION_CONFLICT');
      await tx.collectionMembership.deleteMany({ where: { collectionId, environmentId } });
      await tx.collection.delete({ where: { id: collectionId } });
    }, { maxWait: 10000, timeout: 15000 });
  }

  async removeEnvironmentInTransaction(tx: import('../../platform/persistence/generated/client').Prisma.TransactionClient, environmentId: string): Promise<void> {
    await tx.collectionMembership.deleteMany({ where: { environmentId } });
    await tx.collection.deleteMany({ where: { environmentId } });
  }

  async countSavedItemsByEnvironment(actor: AuthorizedAccountActor): Promise<Map<string, number>> {
    const owned = await this.environments.listOwned(actor);
    if (!owned.length) return new Map();
    const rows = await this.prisma.vocabularyItem.groupBy({ by: ['environmentId'],
      where: { accountId: actor.accountId, environmentId: { in: owned.map((item) => item.id) }, deletedAt: null },
      _count: { _all: true } });
    return new Map(rows.map((row) => [row.environmentId, row._count._all]));
  }

  async createCollection(
    actor: AuthorizedAccountActor,
    environmentId: string,
    contextVersion: bigint,
    name: string,
  ): Promise<CollectionSummary> {
    let normalized: ReturnType<typeof collectionName>;
    try {
      normalized = collectionName(name);
    } catch {
      throw new LibraryError('COLLECTION_NAME_INVALID');
    }
    return this.prisma.$transaction(async (tx) => {
      await this.environments.assertActiveContextInTransaction(
        tx,
        actor,
        environmentId,
        contextVersion,
      );
      const exists = await tx.collection.findFirst({
        where: { environmentId, nameKey: normalized.key, deletedAt: null },
      });
      if (exists) throw new LibraryError('COLLECTION_NAME_EXISTS');
      const count = await tx.collection.count({
        where: { environmentId, deletedAt: null },
      });
      if (count >= 50) throw new LibraryError('COLLECTION_LIMIT');
      const created = await tx.collection.create({
        data: {
          accountId: actor.accountId,
          environmentId,
          name: normalized.display,
          nameKey: normalized.key,
        },
      });
      return {
        id: created.id,
        name: created.name!,
        version: created.version,
        itemCount: 0,
      };
    });
  }

  async renameCollection(
    actor: AuthorizedAccountActor,
    environmentId: string,
    contextVersion: bigint,
    collectionId: string,
    expectedVersion: number,
    name: string,
  ): Promise<CollectionSummary> {
    let normalized: ReturnType<typeof collectionName>;
    try {
      normalized = collectionName(name);
    } catch {
      throw new LibraryError('COLLECTION_NAME_INVALID');
    }
    return this.prisma.$transaction(async (tx) => {
      await this.environments.assertActiveContextInTransaction(
        tx,
        actor,
        environmentId,
        contextVersion,
      );
      const current = await tx.collection.findFirst({
        where: {
          id: collectionId,
          accountId: actor.accountId,
          environmentId,
          deletedAt: null,
        },
      });
      if (!current) throw new LibraryError('COLLECTION_UNAVAILABLE');
      if (current.version !== expectedVersion)
        throw new LibraryError('VERSION_CONFLICT');
      const duplicate = await tx.collection.findFirst({
        where: {
          environmentId,
          nameKey: normalized.key,
          deletedAt: null,
          id: { not: collectionId },
        },
      });
      if (duplicate) throw new LibraryError('COLLECTION_NAME_EXISTS');
      const updated = await tx.collection.updateMany({
        where: { id: collectionId, version: expectedVersion, deletedAt: null },
        data: {
          name: normalized.display,
          nameKey: normalized.key,
          version: { increment: 1 },
        },
      });
      if (updated.count !== 1) throw new LibraryError('VERSION_CONFLICT');
      const itemCount = await tx.collectionMembership.count({
        where: { collectionId },
      });
      return {
        id: collectionId,
        name: normalized.display,
        version: expectedVersion + 1,
        itemCount,
      };
    });
  }

  async addItems(
    actor: AuthorizedAccountActor,
    environmentId: string,
    contextVersion: bigint,
    collectionId: string,
    expectedVersion: number,
    itemIds: string[],
  ): Promise<CollectionSummary> {
    const [result] = await this.addMemberships(
      actor,
      environmentId,
      contextVersion,
      itemIds.map((itemId) => ({ collectionId, itemId, expectedVersion })),
    );
    return result;
  }

  async addMemberships(
    actor: AuthorizedAccountActor,
    environmentId: string,
    contextVersion: bigint,
    pairs: MembershipIntent[],
  ): Promise<CollectionSummary[]> {
    if (pairs.length === 0) throw new LibraryError('ITEMS_REQUIRED');
    const unique = new Map<string, MembershipIntent>();
    const versions = new Map<string, number>();
    for (const pair of pairs) {
      const prior = versions.get(pair.collectionId);
      if (prior !== undefined && prior !== pair.expectedVersion)
        throw new LibraryError('VERSION_CONFLICT');
      versions.set(pair.collectionId, pair.expectedVersion);
      unique.set(`${pair.collectionId}:${pair.itemId}`, pair);
    }
    const intents = [...unique.values()];
    return this.prisma.$transaction(async (tx) => {
      await this.environments.assertActiveContextInTransaction(
        tx,
        actor,
        environmentId,
        contextVersion,
      );
      const collectionIds = [...versions.keys()];
      const collections = await tx.collection.findMany({
        where: {
          id: { in: collectionIds },
          accountId: actor.accountId,
          environmentId,
          deletedAt: null,
        },
      });
      if (collections.length !== collectionIds.length)
        throw new LibraryError('COLLECTION_UNAVAILABLE');
      for (const group of collections) {
        if (group.version !== versions.get(group.id))
          throw new LibraryError('VERSION_CONFLICT');
      }
      const itemIds = [...new Set(intents.map((pair) => pair.itemId))];
      await this.vocabulary.assertLiveIdsInTransaction(
        tx,
        environmentId,
        itemIds,
      );
      const existing = await tx.collectionMembership.findMany({
        where: {
          collectionId: { in: collectionIds },
          vocabularyItemId: { in: itemIds },
        },
        select: { collectionId: true, vocabularyItemId: true },
      });
      const existingPairs = new Set(
        existing.map((pair) => `${pair.collectionId}:${pair.vocabularyItemId}`),
      );
      const missing = intents.filter(
        (pair) => !existingPairs.has(`${pair.collectionId}:${pair.itemId}`),
      );
      if (missing.length)
        await tx.collectionMembership.createMany({
          data: missing.map((pair) => ({
            collectionId: pair.collectionId,
            vocabularyItemId: pair.itemId,
            environmentId,
          })),
        });
      for (const group of collections) {
        if (missing.some((pair) => pair.collectionId === group.id)) {
          const changed = await tx.collection.updateMany({
            where: { id: group.id, version: group.version, deletedAt: null },
            data: { version: { increment: 1 } },
          });
          if (changed.count !== 1) throw new LibraryError('VERSION_CONFLICT');
        }
      }
      const result: CollectionSummary[] = [];
      for (const group of collections.sort((a, b) =>
        a.id.localeCompare(b.id),
      )) {
        result.push({
          id: group.id,
          name: group.name!,
          version:
            group.version +
            (missing.some((pair) => pair.collectionId === group.id) ? 1 : 0),
          itemCount: await tx.collectionMembership.count({
            where: { collectionId: group.id },
          }),
        });
      }
      return result;
    });
  }

  async removeItem(
    actor: AuthorizedAccountActor,
    environmentId: string,
    contextVersion: bigint,
    collectionId: string,
    expectedVersion: number,
    itemId: string,
  ): Promise<CollectionSummary> {
    return this.prisma.$transaction(async (tx) => {
      await this.environments.assertActiveContextInTransaction(
        tx,
        actor,
        environmentId,
        contextVersion,
      );
      const collection = await tx.collection.findFirst({
        where: {
          id: collectionId,
          accountId: actor.accountId,
          environmentId,
          deletedAt: null,
        },
      });
      if (!collection) throw new LibraryError('COLLECTION_UNAVAILABLE');
      if (collection.version !== expectedVersion)
        throw new LibraryError('VERSION_CONFLICT');
      const removed = await tx.collectionMembership.deleteMany({
        where: { collectionId, vocabularyItemId: itemId, environmentId },
      });
      if (removed.count > 0) {
        const changed = await tx.collection.updateMany({
          where: {
            id: collectionId,
            version: expectedVersion,
            deletedAt: null,
          },
          data: { version: { increment: 1 } },
        });
        if (changed.count !== 1) throw new LibraryError('VERSION_CONFLICT');
      }
      return {
        id: collection.id,
        name: collection.name!,
        version: collection.version + (removed.count ? 1 : 0),
        itemCount: await tx.collectionMembership.count({
          where: { collectionId },
        }),
      };
    });
  }

  async listCollections(
    actor: AuthorizedAccountActor,
    environmentId: string,
    contextVersion: bigint,
  ): Promise<CollectionSummary[]> {
    return this.prisma.$transaction(async (tx) => {
      await this.environments.assertActiveContextInTransaction(
        tx,
        actor,
        environmentId,
        contextVersion,
      );
      const rows = await tx.collection.findMany({
        where: { accountId: actor.accountId, environmentId, deletedAt: null },
        include: { _count: { select: { memberships: true } } },
        orderBy: [{ createdAt: 'asc' }, { id: 'asc' }],
      });
      return rows.map((row) => ({
        id: row.id,
        name: row.name!,
        version: row.version,
        itemCount: row._count.memberships,
      }));
    });
  }

  async ownedCollectionEnvironment(
    actor: AuthorizedAccountActor,
    collectionId: string,
  ): Promise<string> {
    const collection = await this.prisma.collection.findFirst({
      where: { id: collectionId, accountId: actor.accountId, deletedAt: null },
      select: { environmentId: true },
    });
    if (!collection) throw new LibraryError('COLLECTION_UNAVAILABLE');
    return collection.environmentId;
  }

  async browseVocabulary(
    actor: AuthorizedAccountActor,
    environmentId: string,
    contextVersion: bigint,
    options: VocabularyBrowseOptions = {},
  ): Promise<VocabularyBrowsePage> {
    const sort = options.sort ?? 'newest';
    const limit = options.limit ?? 20;
    if (
      !['newest', 'oldest'].includes(sort) ||
      !Number.isInteger(limit) ||
      limit < 1 ||
      limit > 50 ||
      (options.query?.length ?? 0) > 200 ||
      (options.cursor?.length ?? 0) > 2048 ||
      (options.status !== undefined &&
        !['NOT_STUDIED', 'LEARNING', 'NEEDS_REVIEW', 'MASTERED'].includes(
          options.status,
        )) ||
      (options.reviewDue === true && options.sort !== undefined)
    )
      throw new LibraryError('QUERY_INVALID');
    const query = foldText17((options.query ?? '').trim());
    const scope = JSON.stringify({
      accountId: actor.accountId,
      environmentId,
      contextVersion: contextVersion.toString(),
      sort,
      query,
      collectionId: options.collectionId ?? null,
      status: options.status ?? null,
      reviewDue: options.reviewDue ?? null,
    });
    const cursor = options.cursor
      ? this.readCursor(options.cursor, scope)
      : null;
    return this.prisma.$transaction(async (tx) => {
      await this.environments.assertActiveContextInTransaction(
        tx,
        actor,
        environmentId,
        contextVersion,
      );
      let memberIds: Set<string> | null = null;
      if (options.collectionId) {
        const group = await tx.collection.findFirst({
          where: {
            id: options.collectionId,
            accountId: actor.accountId,
            environmentId,
            deletedAt: null,
          },
        });
        if (!group) throw new LibraryError('COLLECTION_UNAVAILABLE');
        const members = await tx.collectionMembership.findMany({
          where: { collectionId: group.id, environmentId },
          select: { vocabularyItemId: true },
          take: 5001,
        });
        if (members.length > 5000) throw new LibraryError('QUERY_TOO_BROAD');
        memberIds = new Set(members.map((member) => member.vocabularyItemId));
      }
      const all = await this.vocabulary.listLiveInTransaction(
        tx,
        environmentId,
        5001,
      );
      if (all.length > 5000) throw new LibraryError('QUERY_TOO_BROAD');
      const day = await this.calendar.currentDayInTransaction(
        tx,
        actor.accountId,
      );
      const progressRows = await tx.vocabularyProgress.findMany({
        where: {
          environmentId,
          vocabularyItemId: { in: all.map((item) => item.id) },
        },
      });
      const progressByItem = new Map(
        progressRows.map((row) => [row.vocabularyItemId, row]),
      );
      const enriched: ProgressVocabularySnapshot[] = all.map((item) => {
        const progress = progressByItem.get(item.id);
        const materialChanged =
          progress !== undefined &&
          progress.materialVersion !== item.materialVersion;
        const reviewDue =
          materialChanged ||
          !!(
            progress?.nextDueOrdinal !== null &&
            progress?.nextDueOrdinal !== undefined &&
            progress.nextDueOrdinal <= day.ordinal
          );
        const status: LibraryVocabularyStatus =
          materialChanged || reviewDue
            ? 'NEEDS_REVIEW'
            : ((progress?.status as LibraryVocabularyStatus | undefined) ??
              'NOT_STUDIED');
        return {
          ...item,
          status,
          reviewDue,
          dueOrdinal: materialChanged
            ? day.ordinal
            : (progress?.nextDueOrdinal ?? null),
        };
      });
      const filtered = enriched.filter((item) => {
        if (memberIds && !memberIds.has(item.id)) return false;
        if (options.status && options.status !== item.status) return false;
        if (
          options.reviewDue !== undefined &&
          options.reviewDue !== item.reviewDue
        )
          return false;
        if (!query) return true;
        return [item.term, item.meaningVi, item.readingText].some(
          (part) => part && foldText17(part).includes(query),
        );
      });
      filtered.sort((a, b) => {
        if (options.reviewDue === true) {
          const due = (a.dueOrdinal ?? 0n) - (b.dueOrdinal ?? 0n);
          return due < 0n ? -1 : due > 0n ? 1 : a.id.localeCompare(b.id);
        }
        const time = a.savedAt.getTime() - b.savedAt.getTime();
        const tie = a.id.localeCompare(b.id);
        return sort === 'oldest' ? time || tie : -(time || tie);
      });
      const after = cursor
        ? filtered.filter((item) => {
            if (options.reviewDue === true) {
              const due = (item.dueOrdinal ?? 0n) - BigInt(cursor.dueOrdinal!);
              return (
                due > 0n || (due === 0n && item.id.localeCompare(cursor.id) > 0)
              );
            }
            const time = item.savedAt.getTime() - cursor.savedAt;
            const tie = item.id.localeCompare(cursor.id);
            return sort === 'oldest'
              ? time > 0 || (time === 0 && tie > 0)
              : time < 0 || (time === 0 && tie < 0);
          })
        : filtered;
      const items = after.slice(0, limit);
      const hasMore = after.length > limit;
      const last = items.at(-1);
      return {
        items,
        hasMore,
        nextCursor:
          hasMore && last
            ? this.writeCursor(scope, last, options.reviewDue === true)
            : null,
      };
    });
  }

  private writeCursor(
    scope: string,
    last: ProgressVocabularySnapshot,
    dueSort: boolean,
  ): string {
    const payload = Buffer.from(
      JSON.stringify({
        scope,
        savedAt: last.savedAt.getTime(),
        dueOrdinal: dueSort ? last.dueOrdinal?.toString() : null,
        id: last.id,
      }),
    ).toString('base64url');
    const signature = createHmac('sha256', this.cursorKey)
      .update(payload)
      .digest('base64url');
    return `${payload}.${signature}`;
  }

  private readCursor(
    value: string,
    scope: string,
  ): { savedAt: number; dueOrdinal: string | null; id: string } {
    const parts = value.split('.');
    if (parts.length !== 2 || !parts[0] || !parts[1])
      throw new LibraryError('CURSOR_INVALID');
    const expected = createHmac('sha256', this.cursorKey)
      .update(parts[0])
      .digest();
    let actual: Buffer;
    try {
      actual = Buffer.from(parts[1], 'base64url');
    } catch {
      throw new LibraryError('CURSOR_INVALID');
    }
    if (actual.length !== expected.length || !timingSafeEqual(actual, expected))
      throw new LibraryError('CURSOR_INVALID');
    try {
      const payload = JSON.parse(
        Buffer.from(parts[0], 'base64url').toString('utf8'),
      ) as {
        scope: string;
        savedAt: number;
        dueOrdinal: string | null;
        id: string;
      };
      if (
        payload.scope !== scope ||
        !Number.isFinite(payload.savedAt) ||
        (payload.dueOrdinal !== null &&
          (typeof payload.dueOrdinal !== 'string' ||
            !/^[0-9]+$/u.test(payload.dueOrdinal))) ||
        typeof payload.id !== 'string'
      )
        throw new Error();
      return {
        savedAt: payload.savedAt,
        dueOrdinal: payload.dueOrdinal,
        id: payload.id,
      };
    } catch {
      throw new LibraryError('CURSOR_INVALID');
    }
  }
}
