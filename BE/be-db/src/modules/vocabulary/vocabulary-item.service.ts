import { Injectable } from '@nestjs/common';
import type { Prisma, VocabularyItem } from '../../platform/persistence/generated/client';
import { PrismaService } from '../../platform/persistence/prisma.service';
import { foldText17 } from '../../platform/text/unicode17';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';
import { EnvironmentService, type LearningLanguage } from '../learning-environment/environment.service';
import { PracticeProgressService } from '../progress/practice-progress.service';
import { validateDuplicateReview, type DraftEdit, type DuplicateReview } from './domain/draft-policy';
import { prepareSavedEdit } from './domain/saved-edit-policy';
import type { VocabularyContent } from './domain/vocabulary-content';
import { VocabularyError } from './vocabulary.error';

export interface VocabularyItemView {
  itemId: string; environmentId: string; language: string; sourceLabel: string | null;
  term: string; meaningVi: string; exampleTarget: string; exampleVi: string;
  readingText: string | null; readingKind: string | null; partOfSpeech: string | null;
  contentVersion: number; materialVersion: number; savedAt: string;
  status: string; reviewDue: boolean; nextDueOrdinal: string | null;
}

@Injectable()
export class VocabularyItemService {
  constructor(private readonly prisma: PrismaService, private readonly environments: EnvironmentService, private readonly progress: PracticeProgressService) {}

  async read(actor: AuthorizedAccountActor, itemId: string, contextVersion: bigint): Promise<VocabularyItemView> {
    return this.prisma.$transaction(async (tx) => this.readInTransaction(tx, actor, itemId, contextVersion));
  }

  async edit(actor: AuthorizedAccountActor, itemId: string, contextVersion: bigint, expectedVersion: number, edit: DraftEdit, review?: DuplicateReview): Promise<VocabularyItemView> {
    try { return await this.prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT pg_advisory_xact_lock(hashtext('vocabulary-item'), hashtext(${itemId}))`;
      const row = await tx.vocabularyItem.findFirst({ where: { id: itemId, accountId: actor.accountId, deletedAt: null } });
      if (!row) throw new VocabularyError('ITEM_UNAVAILABLE');
      await this.environments.assertActiveContextInTransaction(tx, actor, row.environmentId, contextVersion);
      if (row.contentVersion !== expectedVersion) throw new VocabularyError('VERSION_CONFLICT');
      const environment = await tx.learningEnvironment.findUniqueOrThrow({ where: { id: row.environmentId } });
      const current = this.content(row);
      let prepared: ReturnType<typeof prepareSavedEdit>;
      try { prepared = prepareSavedEdit(environment.languageCode as LearningLanguage, current, edit); }
      catch { throw new VocabularyError('CONTENT_INVALID'); }
      if (!prepared.changed) return this.view(tx, actor, row, environment.languageCode);
      const next = prepared.content;
      const nextKey = foldText17(next.term.trim());
      if (!review) throw new VocabularyError('DUPLICATE_REVIEW_REQUIRED');
      await tx.$executeRaw`SELECT pg_advisory_xact_lock(hashtext(${row.environmentId}), hashtext(${nextKey}))`;
      const matches = await tx.vocabularyItem.findMany({ where: { accountId: actor.accountId, environmentId: row.environmentId, termKey: nextKey, id: { not: itemId }, deletedAt: null }, select: { id: true, materialVersion: true } });
      try {
        if (validateDuplicateReview(matches.map((item) => ({ id: item.id, version: item.materialVersion })), review) !== null) throw new Error('MERGE_NOT_SUPPORTED');
      } catch { throw new VocabularyError('DUPLICATE_REVIEW_REQUIRED'); }
      const changed = await tx.vocabularyItem.updateMany({ where: { id: itemId, accountId: actor.accountId, environmentId: row.environmentId, deletedAt: null, contentVersion: expectedVersion }, data: {
        term: next.term, termKey: nextKey, meaningVi: next.meaningVi, exampleTarget: next.exampleTarget, exampleVi: next.exampleVi,
        readingText: next.readingText ?? null, readingKind: next.readingKind ?? null, partOfSpeech: next.partOfSpeech ?? null,
        audioObjectKey: null, audioContentVersion: null, contentVersion: { increment: 1 }, materialVersion: { increment: 1 },
      } });
      if (changed.count !== 1) throw new VocabularyError('VERSION_CONFLICT');
      await this.progress.markMaterialChangeInTransaction(tx, actor.accountId, row.environmentId, itemId, row.materialVersion + 1);
      return this.view(tx, actor, await tx.vocabularyItem.findUniqueOrThrow({ where: { id: itemId } }), environment.languageCode);
    }, { maxWait: 10000, timeout: 15000 }); }
    catch (error) {
      if ((error as { code?: string }).code === 'P2034') throw new VocabularyError('VERSION_CONFLICT');
      throw error;
    }
  }

  private content(row: VocabularyItem): VocabularyContent {
    if (!row.term || !row.meaningVi || !row.exampleTarget || !row.exampleVi) throw new VocabularyError('CONTENT_INVALID');
    return { term: row.term, meaningVi: row.meaningVi, exampleTarget: row.exampleTarget, exampleVi: row.exampleVi,
      readingText: row.readingText ?? undefined, readingKind: row.readingKind as VocabularyContent['readingKind'] ?? undefined,
      partOfSpeech: row.partOfSpeech ?? undefined, partOfSpeechGrounded: !!row.partOfSpeech,
      contentVersion: row.contentVersion, audioContentVersion: row.audioContentVersion ?? undefined };
  }

  private async readInTransaction(tx: Prisma.TransactionClient, actor: AuthorizedAccountActor, itemId: string, contextVersion: bigint): Promise<VocabularyItemView> {
    const row = await tx.vocabularyItem.findFirst({ where: { id: itemId, accountId: actor.accountId, deletedAt: null } });
    if (!row) throw new VocabularyError('ITEM_UNAVAILABLE');
    await this.environments.assertActiveContextInTransaction(tx, actor, row.environmentId, contextVersion);
    const environment = await tx.learningEnvironment.findUniqueOrThrow({ where: { id: row.environmentId } });
    return this.view(tx, actor, row, environment.languageCode);
  }

  private async view(tx: Prisma.TransactionClient, actor: AuthorizedAccountActor, row: VocabularyItem, language: string): Promise<VocabularyItemView> {
    if (!row.term || !row.meaningVi || !row.exampleTarget || !row.exampleVi) throw new VocabularyError('CONTENT_INVALID');
    const state = await this.progress.readItemStateInTransaction(tx, actor.accountId, row.environmentId, row.id, row.materialVersion);
    return {
      itemId: row.id, environmentId: row.environmentId, language, sourceLabel: row.sourceLabel,
      term: row.term, meaningVi: row.meaningVi, exampleTarget: row.exampleTarget, exampleVi: row.exampleVi,
      readingText: row.readingText, readingKind: row.readingKind, partOfSpeech: row.partOfSpeech,
      contentVersion: row.contentVersion, materialVersion: row.materialVersion, savedAt: row.savedAt.toISOString(),
      ...state,
    };
  }
}
