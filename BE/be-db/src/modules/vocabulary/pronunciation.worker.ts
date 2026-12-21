import { Inject, Injectable, OnModuleDestroy, OnModuleInit } from '@nestjs/common';
import { PrismaService } from '../../platform/persistence/prisma.service';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';
import { EnvironmentService, type LearningLanguage } from '../learning-environment/environment.service';
import { LocalAudioStore } from './local-audio.store';
import { TTS_PORT, type TtsPort } from './tts.port';

interface JobContext { accountId: string; originSessionId: string; environmentId: string; contextVersion: string }
function contextOf(value: unknown): JobContext | null {
  if (!value || typeof value !== 'object' || Array.isArray(value)) return null;
  const row = value as Record<string, unknown>;
  if (['accountId','originSessionId','environmentId','contextVersion'].some((name) => typeof row[name] !== 'string')) return null;
  return row as unknown as JobContext;
}

@Injectable()
export class PronunciationWorker implements OnModuleInit, OnModuleDestroy {
  private timer?: ReturnType<typeof setInterval>;
  private running = false;
  constructor(private readonly prisma: PrismaService, private readonly environments: EnvironmentService,
    @Inject(TTS_PORT) private readonly tts: TtsPort, private readonly store: LocalAudioStore) {}

  onModuleInit(): void { this.timer = setInterval(() => { void this.tick().catch(() => undefined); }, 1000); this.timer.unref(); }
  onModuleDestroy(): void { if (this.timer) clearInterval(this.timer); }

  async tick(): Promise<void> {
    if (this.running) return;
    this.running = true;
    try {
      this.store.sweep();
      await this.prisma.durableJob.updateMany({ where: { jobKind: 'PRONUNCIATION_GENERATE', status: 'RUNNING', updatedAt: { lte: new Date(Date.now() - 2 * 60_000) } }, data: { status: 'FAILED', lastErrorCode: 'OUTCOME_UNKNOWN' } });
      const jobs = await this.prisma.durableJob.findMany({ where: { jobKind: 'PRONUNCIATION_GENERATE', status: 'PENDING', dueAt: { lte: new Date() } }, orderBy: { dueAt: 'asc' }, take: 10 });
      for (const job of jobs) await this.process(job.id);
    } finally { this.running = false; }
  }

  private async process(id: string): Promise<void> {
    const job = await this.prisma.$transaction(async (tx) => {
      const changed = await tx.durableJob.updateMany({ where: { id, status: 'PENDING' }, data: { status: 'RUNNING', attemptCount: { increment: 1 } } });
      return changed.count ? tx.durableJob.findUniqueOrThrow({ where: { id } }) : null;
    });
    if (!job) return;
    const context = contextOf(job.payloadMinimal);
    const match = /^PRONUNCIATION:(VOCABULARY_ITEM|VOCABULARY_DRAFT):([0-9a-f-]{36}):([1-9][0-9]*)$/u.exec(job.dedupeKey);
    if (!context || !match || match[1] !== job.sourceKind || match[2] !== job.sourceRef) {
      await this.fail(id, 'JOB_INVALID'); return;
    }
    const version = Number(match[3]);
    const actor = { accountId: context.accountId, sessionId: context.originSessionId } as AuthorizedAccountActor;
    let bytes: Buffer;
    try {
      const source = await this.prisma.$transaction(async (tx) => {
        const row = job.sourceKind === 'VOCABULARY_DRAFT'
          ? await tx.vocabularyDraft.findFirst({ where: { id: job.sourceRef, accountId: context.accountId, originSessionId: context.originSessionId, status: 'READY', contentVersion: version } })
          : await tx.vocabularyItem.findFirst({ where: { id: job.sourceRef, accountId: context.accountId, deletedAt: null, contentVersion: version } });
        if (!row || row.environmentId !== context.environmentId || !row.term || (job.sourceKind === 'VOCABULARY_DRAFT' && 'expiresAt' in row && row.expiresAt && row.expiresAt <= new Date())) throw new Error('SOURCE_INVALIDATED');
        await this.environments.assertActiveContextInTransaction(tx, actor, row.environmentId, BigInt(context.contextVersion));
        return { language: job.sourceKind === 'VOCABULARY_DRAFT' && 'languageCode' in row ? row.languageCode as LearningLanguage :
          (await tx.learningEnvironment.findUniqueOrThrow({ where: { id: row.environmentId } })).languageCode as LearningLanguage,
          term: row.term, readingText: row.readingText };
      });
      bytes = await this.tts.synthesize({ ...source, sourceKind: job.sourceKind as 'VOCABULARY_ITEM' | 'VOCABULARY_DRAFT', sourceRef: job.sourceRef, contentVersion: version });
      this.store.put(job.dedupeKey, bytes);
    } catch (error) {
      await this.fail(id, error instanceof Error && error.message === 'TTS_FIXTURE_UNAVAILABLE' ? 'TTS_UNAVAILABLE' : 'TTS_FAILED');
      return;
    }
    try {
      await this.prisma.$transaction(async (tx) => {
        const current = await tx.durableJob.findUnique({ where: { id } });
        if (current?.status !== 'RUNNING') throw new Error('JOB_INVALIDATED');
        await this.environments.assertActiveContextInTransaction(tx, actor, context.environmentId, BigInt(context.contextVersion));
        if (job.sourceKind === 'VOCABULARY_DRAFT') {
          const changed = await tx.vocabularyDraft.updateMany({ where: { id: job.sourceRef, accountId: context.accountId, originSessionId: context.originSessionId,
            environmentId: context.environmentId, contentVersion: version, status: 'READY', OR: [{ expiresAt: null }, { expiresAt: { gt: new Date() } }] }, data: { audioContentVersion: version } });
          if (changed.count !== 1) throw new Error('SOURCE_INVALIDATED');
        } else {
          const changed = await tx.vocabularyItem.updateMany({ where: { id: job.sourceRef, accountId: context.accountId, environmentId: context.environmentId,
            contentVersion: version, deletedAt: null }, data: { audioObjectKey: job.dedupeKey, audioContentVersion: version } });
          if (changed.count !== 1) throw new Error('SOURCE_INVALIDATED');
        }
        await tx.durableJob.update({ where: { id }, data: { status: 'DONE', lastErrorCode: null } });
      });
    } catch {
      this.store.remove(job.dedupeKey);
      await this.fail(id, 'SOURCE_INVALIDATED');
    }
  }

  private async fail(id: string, code: string): Promise<void> {
    await this.prisma.durableJob.updateMany({ where: { id, status: 'RUNNING' }, data: { status: 'FAILED', lastErrorCode: code } });
  }
}
