import { Injectable } from '@nestjs/common';
import type { Prisma, VocabularyItem } from '../../platform/persistence/generated/client';
import { PrismaService } from '../../platform/persistence/prisma.service';
import { foldText17 } from '../../platform/text/unicode17';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';
import { EnvironmentService, type LearningLanguage } from '../learning-environment/environment.service';
import { PracticeProgressService } from '../progress/practice-progress.service';
import { LibrarySaveService } from '../library/library-save.service';
import { StudyService } from '../study/study.service';
import { LocalAudioStore } from './local-audio.store';
import { pronunciationKey } from './pronunciation.service';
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
  constructor(private readonly prisma: PrismaService, private readonly environments: EnvironmentService, private readonly progress: PracticeProgressService,
    private readonly library: LibrarySaveService, private readonly study: StudyService, private readonly audio: LocalAudioStore) {}

  async removeEnvironmentInTransaction(tx: Prisma.TransactionClient, environmentId: string): Promise<string[]> {
    const [items, drafts] = await Promise.all([
      tx.vocabularyItem.findMany({ where: { environmentId }, select: { id: true, audioObjectKey: true, contentVersion: true } }),
      tx.vocabularyDraft.findMany({ where: { environmentId }, select: { id: true, contentVersion: true } }),
    ]);
    const sourceIds = [...items.map((item) => item.id), ...drafts.map((draft) => draft.id)];
    if (sourceIds.length) await tx.durableJob.deleteMany({ where: { sourceRef: { in: sourceIds }, jobKind: { in: ['VOCABULARY_GENERATE', 'PRONUNCIATION_GENERATE'] } } });
    await tx.vocabularyItem.deleteMany({ where: { environmentId } });
    await tx.vocabularyDraft.deleteMany({ where: { environmentId } });
    return [
      ...items.flatMap((item) => [item.audioObjectKey, pronunciationKey('VOCABULARY_ITEM', item.id, item.contentVersion)]),
      ...drafts.map((draft) => pronunciationKey('VOCABULARY_DRAFT', draft.id, draft.contentVersion)),
    ].filter((key): key is string => !!key);
  }

  discardLocalAudio(keys: readonly string[]): void {
    for (const key of keys) this.audio.remove(key);
  }

  async delete(actor: AuthorizedAccountActor, itemId: string, contextVersion: bigint, expectedVersion: number): Promise<void> {
    const audioKeys = await this.prisma.$transaction(async (tx) => {
      await tx.$executeRaw`SELECT pg_advisory_xact_lock(hashtext('vocabulary-item'), hashtext(${itemId}))`;
      const row = await tx.vocabularyItem.findFirst({ where: { id: itemId, accountId: actor.accountId, deletedAt: null } });
      if (!row) throw new VocabularyError('ITEM_UNAVAILABLE');
      await this.environments.assertActiveContextInTransaction(tx, actor, row.environmentId, contextVersion);
      if (row.contentVersion !== expectedVersion) throw new VocabularyError('VERSION_CONFLICT');
      await this.study.lockSourceInTransaction(tx, row.environmentId);
      await tx.$queryRaw`SELECT id FROM vocabulary_item WHERE id = ${itemId}::uuid FOR UPDATE`;
      await this.library.removeItemReferencesInTransaction(tx, row.environmentId, itemId);
      await this.study.redactItemInTransaction(tx, row.environmentId, itemId);
      await this.progress.removeCurrentItemInTransaction(tx, row.environmentId, itemId);
      const drafts = await tx.vocabularyDraft.findMany({ where: { accountId: actor.accountId, OR: row.sourceDraftId ? [{ id: row.sourceDraftId }, { savedItemId: itemId }] : [{ savedItemId: itemId }] }, select: { id: true, contentVersion: true } });
      await tx.vocabularyDraft.updateMany({ where: { accountId: actor.accountId, OR: row.sourceDraftId ? [{ id: row.sourceDraftId }, { savedItemId: itemId }] : [{ savedItemId: itemId }] }, data: {
        status: 'INVALID', term: null, termKey: null, readingText: null, readingKind: null, partOfSpeech: null,
        meaningVi: null, exampleTarget: null, exampleVi: null, sourceLabel: '', savedItemId: null,
      } });
      await tx.durableJob.updateMany({ where: { jobKind: 'PRONUNCIATION_GENERATE', sourceRef: { in: [itemId, ...drafts.map((draft) => draft.id)] }, status: { in: ['PENDING', 'RUNNING'] } }, data: { status: 'CANCELLED', leaseOwner: null, leaseUntil: null } });
      await tx.vocabularyItem.delete({ where: { id: itemId } });
      return [row.audioObjectKey, pronunciationKey('VOCABULARY_ITEM', itemId, row.contentVersion), ...drafts.map((draft) => pronunciationKey('VOCABULARY_DRAFT', draft.id, draft.contentVersion))].filter((key): key is string => !!key);
    }, { maxWait: 10000, timeout: 15000 });
    for (const key of audioKeys) this.audio.remove(key);
  }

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
