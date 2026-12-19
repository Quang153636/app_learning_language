import { Injectable } from '@nestjs/common';
import type { Prisma, VocabularyDraft, VocabularyItem } from '../../platform/persistence/generated/client';
import { PrismaService } from '../../platform/persistence/prisma.service';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';
import { EnvironmentService } from '../learning-environment/environment.service';
import { LocalAudioStore } from './local-audio.store';
import { VocabularyError } from './vocabulary.error';

export interface PronunciationTarget { draftId?: string; itemId?: string }
export interface AudioAvailability { status: 'AVAILABLE' | 'PROCESSING' | 'UNAVAILABLE' | 'FAILED'; contentVersion: number; playbackUrl: string | null; failureCode: string | null }
type TargetRow = { kind: 'VOCABULARY_DRAFT'; row: VocabularyDraft } | { kind: 'VOCABULARY_ITEM'; row: VocabularyItem };

export function pronunciationKey(kind: TargetRow['kind'], id: string, version: number): string {
  return `PRONUNCIATION:${kind}:${id}:${version}`;
}
function targetId(target: PronunciationTarget): string {
  if (!!target.draftId === !!target.itemId) throw new VocabularyError('TARGET_INVALID');
  return (target.draftId ?? target.itemId)!;
}
function location(target: PronunciationTarget, contentVersion: number): string {
  const query = new URLSearchParams({ ...(target.draftId ? { draftId: target.draftId } : { itemId: target.itemId! }), contentVersion: String(contentVersion) });
  return `/api/v1/pronunciations?${query.toString()}`;
}

@Injectable()
export class PronunciationService {
  constructor(private readonly prisma: PrismaService, private readonly environments: EnvironmentService, private readonly store: LocalAudioStore) {}

  async read(actor: AuthorizedAccountActor, target: PronunciationTarget, contentVersion: number, contextVersion: bigint): Promise<AudioAvailability> {
    return this.prisma.$transaction(async (tx) => {
      const source = await this.requireTarget(tx, actor, target, contentVersion, contextVersion);
      return this.availability(tx, target, source, contentVersion);
    });
  }

  async request(actor: AuthorizedAccountActor, target: PronunciationTarget, contentVersion: number, contextVersion: bigint): Promise<AudioAvailability> {
    if (!actor.sessionId) throw new VocabularyError('ORIGINAL_SESSION_REQUIRED');
    return this.prisma.$transaction(async (tx) => {
      const source = await this.requireTarget(tx, actor, target, contentVersion, contextVersion);
      const id = targetId(target);
      const key = pronunciationKey(source.kind, id, contentVersion);
      await tx.$executeRaw`SELECT pg_advisory_xact_lock(hashtext('pronunciation'), hashtext(${key}))`;
      const current = await this.availability(tx, target, source, contentVersion);
      if (current.status === 'AVAILABLE' || current.status === 'PROCESSING') return current;
      const existing = await tx.durableJob.findUnique({ where: { dedupeKey: key } });
      if (existing?.lastErrorCode === 'OUTCOME_UNKNOWN') return current;
      if (existing && existing.attemptCount >= 2) return { status: 'FAILED', contentVersion, playbackUrl: null, failureCode: 'ATTEMPT_LIMIT' };
      if (existing) await tx.durableJob.update({ where: { id: existing.id }, data: { status: 'PENDING', dueAt: new Date(), lastErrorCode: null,
        payloadMinimal: { accountId: actor.accountId, originSessionId: actor.sessionId, environmentId: source.row.environmentId, contextVersion: contextVersion.toString() } } });
      else await tx.durableJob.create({ data: {
        jobKind: 'PRONUNCIATION_GENERATE', sourceKind: source.kind, sourceRef: id, dedupeKey: key, dueAt: new Date(), status: 'PENDING',
        payloadMinimal: { accountId: actor.accountId, originSessionId: actor.sessionId, environmentId: source.row.environmentId, contextVersion: contextVersion.toString() },
      } });
      return { status: 'PROCESSING', contentVersion, playbackUrl: null, failureCode: null };
    });
  }

  async audio(actor: AuthorizedAccountActor, target: PronunciationTarget, contentVersion: number, contextVersion: bigint): Promise<Buffer> {
    return this.prisma.$transaction(async (tx) => {
      const source = await this.requireTarget(tx, actor, target, contentVersion, contextVersion);
      const key = pronunciationKey(source.kind, targetId(target), contentVersion);
      if (source.row.audioContentVersion !== contentVersion) throw new VocabularyError('AUDIO_UNAVAILABLE');
      const bytes = this.store.read(key);
      if (!bytes) throw new VocabularyError('AUDIO_UNAVAILABLE');
      return bytes;
    });
  }

  private async requireTarget(tx: Prisma.TransactionClient, actor: AuthorizedAccountActor, target: PronunciationTarget, version: number, contextVersion: bigint): Promise<TargetRow> {
    const id = targetId(target);
    if (!Number.isSafeInteger(version) || version < 1) throw new VocabularyError('VERSION_INVALID');
    if (target.draftId) {
      const row = await tx.vocabularyDraft.findFirst({ where: { id, accountId: actor.accountId, originSessionId: actor.sessionId } });
      if (!row) throw new VocabularyError('DRAFT_UNAVAILABLE');
      if (row.contextVersion !== contextVersion || row.status !== 'READY' || (row.expiresAt && row.expiresAt <= new Date())) throw new VocabularyError('DRAFT_INVALIDATED');
      await this.environments.assertActiveContextInTransaction(tx, actor, row.environmentId, contextVersion);
      if (row.contentVersion !== version) throw new VocabularyError('VERSION_CONFLICT');
      return { kind: 'VOCABULARY_DRAFT', row };
    }
    const row = await tx.vocabularyItem.findFirst({ where: { id, accountId: actor.accountId, deletedAt: null } });
    if (!row) throw new VocabularyError('ITEM_UNAVAILABLE');
    await this.environments.assertActiveContextInTransaction(tx, actor, row.environmentId, contextVersion);
    if (row.contentVersion !== version) throw new VocabularyError('VERSION_CONFLICT');
    return { kind: 'VOCABULARY_ITEM', row };
  }

  private async availability(tx: Prisma.TransactionClient, target: PronunciationTarget, source: TargetRow, version: number): Promise<AudioAvailability> {
    const key = pronunciationKey(source.kind, targetId(target), version);
    if (source.row.audioContentVersion === version && this.store.read(key)) return { status: 'AVAILABLE', contentVersion: version, playbackUrl: location(target, version).replace('/pronunciations?', '/pronunciations/audio?'), failureCode: null };
    const job = await tx.durableJob.findUnique({ where: { dedupeKey: key } });
    if (job?.status === 'PENDING' || job?.status === 'RUNNING') return { status: 'PROCESSING', contentVersion: version, playbackUrl: null, failureCode: null };
    if (job?.status === 'FAILED') return { status: 'FAILED', contentVersion: version, playbackUrl: null, failureCode: job.lastErrorCode ?? 'TTS_UNAVAILABLE' };
    return { status: 'UNAVAILABLE', contentVersion: version, playbackUrl: null, failureCode: null };
  }
}
