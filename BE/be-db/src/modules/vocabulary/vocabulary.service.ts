import { createHash, randomUUID } from 'node:crypto';
import { Injectable } from '@nestjs/common';
import type { Prisma, VocabularyDraft, VocabularyItem } from '../../platform/persistence/generated/client';
import { PrismaService } from '../../platform/persistence/prisma.service';
import { foldText17 } from '../../platform/text/unicode17';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';
import { EnvironmentService, type LearningLanguage } from '../learning-environment/environment.service';
import { CameraService } from '../camera/camera.service';
import { LibrarySaveService } from '../library/library-save.service';
import { LibraryError } from '../library/library.error';
import { applyDraftEdit, validateDuplicateReview, type DraftEdit, type DuplicateReview } from './domain/draft-policy';
import { validateVocabularyContent, type VocabularyContent } from './domain/vocabulary-content';
import { VocabularyError } from './vocabulary.error';

const DAY = 86_400_000;
export interface DraftView {
  draftId: string; status: string; version: number; generation: number; failureCode: string | null;
  environmentId: string; language: LearningLanguage; sourceRequestId: string; sourceCandidateId: string;
  sourceLabel: string; sourceBox: { x1: number; y1: number; x2: number; y2: number };
  content: VocabularyContent | null; duplicateCandidates: { id: string; version: number; term: string | null; meaningVi: string | null }[];
  savedItemId: string | null;
}
export interface SaveIntent {
  expectedVersion: number; sourceRequestId: string; sourceCandidateId: string;
  duplicateReview: DuplicateReview; collectionIds: string[];
}
export interface SaveResult {
  itemId: string; environmentId: string; term: string; meaningVi: string; exampleTarget: string; exampleVi: string;
  readingText: string | null; readingKind: string | null; partOfSpeech: string | null;
  contentVersion: number; materialVersion: number; savedAt: string; replayed: boolean;
}

function savedView(item: VocabularyItem, replayed: boolean): SaveResult {
  if (!item.term || !item.meaningVi || !item.exampleTarget || !item.exampleVi || item.deletedAt) throw new VocabularyError('DRAFT_INVALIDATED');
  return {
    itemId: item.id, environmentId: item.environmentId, term: item.term, meaningVi: item.meaningVi,
    exampleTarget: item.exampleTarget, exampleVi: item.exampleVi, readingText: item.readingText,
    readingKind: item.readingKind, partOfSpeech: item.partOfSpeech,
    contentVersion: item.contentVersion, materialVersion: item.materialVersion,
    savedAt: item.savedAt.toISOString(), replayed,
  };
}

function contentOf(row: VocabularyDraft): VocabularyContent | null {
  if (!row.term || !row.meaningVi || !row.exampleTarget || !row.exampleVi) return null;
  return {
    term: row.term, meaningVi: row.meaningVi, exampleTarget: row.exampleTarget, exampleVi: row.exampleVi,
    readingText: row.readingText ?? undefined, readingKind: row.readingKind as VocabularyContent['readingKind'] ?? undefined,
    partOfSpeech: row.partOfSpeech ?? undefined, partOfSpeechGrounded: !!row.partOfSpeech,
    contentVersion: row.contentVersion, audioContentVersion: row.audioContentVersion ?? undefined,
  };
}

@Injectable()
export class VocabularyService {
  constructor(private readonly prisma: PrismaService, private readonly environments: EnvironmentService, private readonly camera: CameraService, private readonly librarySave: LibrarySaveService) {}

  async create(actor: AuthorizedAccountActor, requestId: string, candidateId: string, contextVersion: bigint): Promise<DraftView> {
    if (!actor.sessionId) throw new VocabularyError('ORIGINAL_SESSION_REQUIRED');
    try { return await this.prisma.$transaction(async (tx) => {
      const existing = await tx.vocabularyDraft.findUnique({ where: { accountId_sourceRequestRef_sourceCandidateRef: { accountId: actor.accountId, sourceRequestRef: requestId, sourceCandidateRef: candidateId } } });
      if (existing) return this.viewInTransaction(tx, await this.requireDraft(tx, actor, existing.id, contextVersion));
      const source = await this.camera.selectedSourceInTransaction(tx, actor, requestId, contextVersion, candidateId);
      const env = await tx.learningEnvironment.findUniqueOrThrow({ where: { id: source.environmentId } });
      const row = await tx.vocabularyDraft.create({ data: {
        accountId: actor.accountId, environmentId: source.environmentId, originSessionId: actor.sessionId!, contextVersion,
        languageCode: env.languageCode, sourceRequestRef: requestId, sourceCandidateRef: candidateId,
        sourceLabel: source.label, boxX1: source.box.x1, boxY1: source.box.y1, boxX2: source.box.x2, boxY2: source.box.y2,
        status: 'GENERATING',
      } });
      await tx.durableJob.create({ data: {
        jobKind: 'VOCABULARY_GENERATE', sourceKind: 'VOCABULARY_DRAFT', sourceRef: row.id,
        dedupeKey: `VOCABULARY_GENERATE:${row.id}:1`, dueAt: new Date(), expiresAt: null, status: 'PENDING',
      } });
      return this.viewInTransaction(tx, row);
    }); } catch (error) {
      if ((error as { code?: string }).code === 'P2002') {
        const existing = await this.prisma.vocabularyDraft.findUnique({ where: { accountId_sourceRequestRef_sourceCandidateRef: { accountId: actor.accountId, sourceRequestRef: requestId, sourceCandidateRef: candidateId } } });
        if (existing) return this.read(actor, existing.id, contextVersion);
      }
      throw error;
    }
  }

  async read(actor: AuthorizedAccountActor, draftId: string, contextVersion: bigint): Promise<DraftView> {
    return this.prisma.$transaction(async (tx) => this.viewInTransaction(tx, await this.requireDraft(tx, actor, draftId, contextVersion)));
  }

  async edit(actor: AuthorizedAccountActor, draftId: string, contextVersion: bigint, expectedVersion: number, edit: DraftEdit): Promise<DraftView> {
    return this.prisma.$transaction(async (tx) => {
      const row = await this.requireDraft(tx, actor, draftId, contextVersion);
      if (row.version !== expectedVersion) throw new VocabularyError('VERSION_CONFLICT');
      if (row.status !== 'READY') throw new VocabularyError('DRAFT_INVALIDATED');
      if (!Object.values(edit).some((value) => value !== undefined)) throw new VocabularyError('CONTENT_INVALID');
      if (edit.partOfSpeech !== undefined) throw new VocabularyError('CONTENT_INVALID');
      const current = contentOf(row);
      if (!current) throw new VocabularyError('CONTENT_INVALID');
      const next = applyDraftEdit(current, edit);
      if (validateVocabularyContent(row.languageCode as LearningLanguage, next).length) throw new VocabularyError('CONTENT_INVALID');
      const changed = await tx.vocabularyDraft.updateMany({ where: { id: row.id, version: expectedVersion, status: 'READY' }, data: {
        term: next.term, termKey: foldText17(next.term.trim()), meaningVi: next.meaningVi,
        exampleTarget: next.exampleTarget, exampleVi: next.exampleVi,
        readingText: next.readingText ?? null, readingKind: next.readingKind ?? null,
        partOfSpeech: next.partOfSpeech ?? null,
        audioContentVersion: null, contentVersion: next.contentVersion, version: { increment: 1 },
      } });
      if (changed.count !== 1) throw new VocabularyError('VERSION_CONFLICT');
      return this.viewInTransaction(tx, await tx.vocabularyDraft.findUniqueOrThrow({ where: { id: row.id } }));
    });
  }

  async regenerate(actor: AuthorizedAccountActor, draftId: string, contextVersion: bigint, expectedVersion: number, reason: string): Promise<DraftView> {
    if (!reason.trim() || reason.length > 500) throw new VocabularyError('REASON_INVALID');
    return this.prisma.$transaction(async (tx) => {
      const row = await this.requireDraft(tx, actor, draftId, contextVersion);
      if (row.version !== expectedVersion) throw new VocabularyError('VERSION_CONFLICT');
      if (row.status === 'GENERATING') throw new VocabularyError('OUTCOME_UNKNOWN');
      if (row.status === 'SAVED' || row.failureCode === 'OUTCOME_UNKNOWN') throw new VocabularyError('DRAFT_INVALIDATED');
      await this.camera.selectedSourceInTransaction(tx, actor, row.sourceRequestRef, contextVersion, row.sourceCandidateRef);
      const generation = row.generation + 1;
      const changed = await tx.vocabularyDraft.updateMany({ where: { id: row.id, version: expectedVersion }, data: { status: 'GENERATING', generation, version: { increment: 1 }, failureCode: null } });
      if (changed.count !== 1) throw new VocabularyError('VERSION_CONFLICT');
      await tx.durableJob.create({ data: { jobKind: 'VOCABULARY_GENERATE', sourceKind: 'VOCABULARY_DRAFT', sourceRef: row.id, dedupeKey: `VOCABULARY_GENERATE:${row.id}:${generation}`, dueAt: new Date(), status: 'PENDING' } });
      return this.viewInTransaction(tx, await tx.vocabularyDraft.findUniqueOrThrow({ where: { id: row.id } }));
    });
  }

  async save(actor: AuthorizedAccountActor, draftId: string, contextVersion: bigint, key: string, intent: SaveIntent): Promise<SaveResult> {
    if (!key || key.length > 200 || Array.from(key).some((character) => { const code = character.codePointAt(0)!; return code < 32 || code === 127; })) throw new VocabularyError('IDEMPOTENCY_KEY_INVALID');
    if (new Set(intent.collectionIds).size !== intent.collectionIds.length || intent.collectionIds.length > 50) throw new VocabularyError('COLLECTION_INVALID');
    const digest = createHash('sha256').update(JSON.stringify({
      draftId, contextVersion: contextVersion.toString(), expectedVersion: intent.expectedVersion,
      sourceRequestId: intent.sourceRequestId, sourceCandidateId: intent.sourceCandidateId,
      decision: intent.duplicateReview.decision, existingItemId: intent.duplicateReview.existingItemId ?? null,
      reviewedCandidates: [...intent.duplicateReview.reviewedCandidates].sort((a, b) => a.id.localeCompare(b.id)),
      collectionIds: [...intent.collectionIds].sort(),
    })).digest('hex');
    try {
      return await this.prisma.$transaction(async (tx) => {
        await tx.$executeRaw`SELECT pg_advisory_xact_lock(hashtext('vocabulary-draft'), hashtext(${draftId}))`;
        const row = await this.requireDraft(tx, actor, draftId, contextVersion);
        const receiptKey = { scopeKind: 'ACCOUNT', scopeId: actor.accountId, operationKind: 'VOCABULARY_SAVE', requestKey: key };
        const existing = await tx.operationReceipt.findUnique({ where: { scopeKind_scopeId_operationKind_requestKey: receiptKey } });
        if (existing) {
          if (existing.requestDigest !== digest) throw new VocabularyError('IDEMPOTENCY_KEY_REUSE');
          if (!existing.outcomeRef || existing.expiresAt <= new Date()) throw new VocabularyError('RECEIPT_EXPIRED');
          const item = await tx.vocabularyItem.findFirst({ where: { id: existing.outcomeRef, accountId: actor.accountId, environmentId: row.environmentId, deletedAt: null } });
          if (!item) throw new VocabularyError('DRAFT_INVALIDATED');
          return savedView(item, true);
        }
        if (row.status !== 'READY' || row.version !== intent.expectedVersion) throw new VocabularyError('VERSION_CONFLICT');
        if (row.sourceRequestRef !== intent.sourceRequestId || row.sourceCandidateRef !== intent.sourceCandidateId) throw new VocabularyError('CANDIDATE_INVALID');
        const content = contentOf(row);
        if (!content || validateVocabularyContent(row.languageCode as LearningLanguage, content).length) throw new VocabularyError('CONTENT_INVALID');
        await tx.$executeRaw`SELECT pg_advisory_xact_lock(hashtext(${row.environmentId}), hashtext(${row.termKey!}))`;
        const matches = await tx.vocabularyItem.findMany({ where: { accountId: actor.accountId, environmentId: row.environmentId, termKey: row.termKey, deletedAt: null }, select: { id: true, materialVersion: true } });
        let useExisting: string | null;
        try { useExisting = validateDuplicateReview(matches.map((item) => ({ id: item.id, version: item.materialVersion })), intent.duplicateReview); }
        catch { throw new VocabularyError('DUPLICATE_REVIEW_REQUIRED'); }
        const itemId = useExisting ?? randomUUID();
        if (!useExisting) await tx.vocabularyItem.create({ data: {
          id: itemId, accountId: actor.accountId, environmentId: row.environmentId,
          sourceDraftId: row.id, sourceLabel: row.sourceLabel,
          term: content.term, termKey: foldText17(content.term.trim()), meaningVi: content.meaningVi,
          exampleTarget: content.exampleTarget, exampleVi: content.exampleVi,
          readingText: content.readingText, readingKind: content.readingKind,
          partOfSpeech: content.partOfSpeech, contentVersion: content.contentVersion,
          audioContentVersion: content.audioContentVersion,
        } });
        await this.librarySave.attachAtVocabularySave(tx, actor.accountId, row.environmentId, itemId, intent.collectionIds);
        const changed = await tx.vocabularyDraft.updateMany({ where: { id: row.id, version: row.version, status: 'READY' }, data: { status: 'SAVED', savedItemId: itemId, version: { increment: 1 } } });
        if (changed.count !== 1) throw new VocabularyError('VERSION_CONFLICT');
        await tx.operationReceipt.create({ data: { ...receiptKey, requestDigest: digest, outcomeRef: itemId, status: 'ACCEPTED', expiresAt: new Date(Date.now() + DAY) } });
        return savedView(await tx.vocabularyItem.findUniqueOrThrow({ where: { id: itemId } }), false);
      }, { maxWait: 10000, timeout: 15000 });
    } catch (error) {
      if (error instanceof VocabularyError) throw error;
      if (error instanceof LibraryError) throw new VocabularyError(error.code === 'VERSION_CONFLICT' ? 'VERSION_CONFLICT' : 'COLLECTION_INVALID');
      if ((error as { code?: string }).code === 'P2034' || (error as { code?: string }).code === 'P2002') throw new VocabularyError('VERSION_CONFLICT');
      throw error;
    }
  }

  private async requireDraft(tx: Prisma.TransactionClient, actor: AuthorizedAccountActor, id: string, contextVersion: bigint): Promise<VocabularyDraft> {
    const row = await tx.vocabularyDraft.findFirst({ where: { id, accountId: actor.accountId, originSessionId: actor.sessionId } });
    if (!row) throw new VocabularyError('DRAFT_UNAVAILABLE');
    if (row.contextVersion !== contextVersion || (row.expiresAt && row.expiresAt <= new Date())) throw new VocabularyError('DRAFT_INVALIDATED');
    await this.environments.assertActiveContextInTransaction(tx, actor, row.environmentId, contextVersion);
    if (row.status === 'INVALIDATED') throw new VocabularyError('DRAFT_INVALIDATED');
    return row;
  }

  private async viewInTransaction(tx: Prisma.TransactionClient, row: VocabularyDraft): Promise<DraftView> {
    const matches = row.termKey && row.status === 'READY' ? await tx.vocabularyItem.findMany({ where: { accountId: row.accountId, environmentId: row.environmentId, termKey: row.termKey, deletedAt: null }, select: { id: true, materialVersion: true, term: true, meaningVi: true }, orderBy: { id: 'asc' } }) : [];
    return {
      draftId: row.id, status: row.status, version: row.version, generation: row.generation, failureCode: row.failureCode,
      environmentId: row.environmentId, language: row.languageCode as LearningLanguage,
      sourceRequestId: row.sourceRequestRef, sourceCandidateId: row.sourceCandidateRef, sourceLabel: row.sourceLabel,
      sourceBox: { x1: row.boxX1, y1: row.boxY1, x2: row.boxX2, y2: row.boxY2 }, content: contentOf(row),
      duplicateCandidates: matches.map((item) => ({ id: item.id, version: item.materialVersion, term: item.term, meaningVi: item.meaningVi })),
      savedItemId: row.savedItemId,
    };
  }
}
