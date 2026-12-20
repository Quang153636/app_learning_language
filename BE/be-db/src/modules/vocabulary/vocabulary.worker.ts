import {
  Inject,
  Injectable,
  OnModuleDestroy,
  OnModuleInit,
} from '@nestjs/common';
import { PrismaService } from '../../platform/persistence/prisma.service';
import { foldText17 } from '../../platform/text/unicode17';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';
import {
  EnvironmentService,
  type LearningLanguage,
} from '../learning-environment/environment.service';
import { CameraService } from '../camera/camera.service';
import {
  validateVocabularyContent,
  type VocabularyContent,
} from './domain/vocabulary-content';
import {
  VOCABULARY_GENERATION_PORT,
  type VocabularyGenerationPort,
} from './generation.port';

@Injectable()
export class VocabularyWorker implements OnModuleInit, OnModuleDestroy {
  private timer?: ReturnType<typeof setInterval>;
  private running = false;
  constructor(
    private readonly prisma: PrismaService,
    private readonly environments: EnvironmentService,
    private readonly camera: CameraService,
    @Inject(VOCABULARY_GENERATION_PORT)
    private readonly generator: VocabularyGenerationPort,
  ) {}

  onModuleInit(): void {
    this.timer = setInterval(() => {
      void this.tick().catch(() => undefined);
    }, 1000);
    this.timer.unref();
  }
  onModuleDestroy(): void {
    if (this.timer) clearInterval(this.timer);
  }

  async tick(): Promise<void> {
    if (this.running) return;
    this.running = true;
    try {
      await this.recoverStalled();
      const jobs = await this.prisma.durableJob.findMany({
        where: {
          jobKind: 'VOCABULARY_GENERATE',
          status: 'PENDING',
          dueAt: { lte: new Date() },
        },
        take: 10,
        orderBy: { dueAt: 'asc' },
      });
      for (const job of jobs) await this.process(job.id, job.sourceRef);
    } finally {
      this.running = false;
    }
  }

  private async recoverStalled(): Promise<void> {
    const stalled = await this.prisma.durableJob.findMany({
      where: {
        jobKind: 'VOCABULARY_GENERATE',
        status: 'RUNNING',
        updatedAt: { lte: new Date(Date.now() - 2 * 60_000) },
      },
      take: 20,
    });
    for (const job of stalled)
      await this.prisma.$transaction(async (tx) => {
        const changed = await tx.durableJob.updateMany({
          where: {
            id: job.id,
            status: 'RUNNING',
            updatedAt: { lte: new Date(Date.now() - 2 * 60_000) },
          },
          data: { status: 'FAILED', lastErrorCode: 'OUTCOME_UNKNOWN' },
        });
        if (!changed.count) return;
        const row = await tx.vocabularyDraft.findUnique({
          where: { id: job.sourceRef },
        });
        if (
          row?.status === 'GENERATING' &&
          job.dedupeKey === `VOCABULARY_GENERATE:${row.id}:${row.generation}`
        ) {
          await tx.vocabularyDraft.update({
            where: { id: row.id },
            data: {
              status: 'FAILED',
              failureCode: 'OUTCOME_UNKNOWN',
              version: { increment: 1 },
            },
          });
        }
      });
  }

  private async process(jobId: string, draftId: string): Promise<void> {
    const claimed = await this.prisma.$transaction(async (tx) => {
      const changed = await tx.durableJob.updateMany({
        where: { id: jobId, status: 'PENDING' },
        data: { status: 'RUNNING', attemptCount: { increment: 1 } },
      });
      if (changed.count !== 1) return null;
      const draft = await tx.vocabularyDraft.findUnique({
        where: { id: draftId },
      });
      if (
        !draft ||
        draft.status !== 'GENERATING' ||
        `VOCABULARY_GENERATE:${draft.id}:${draft.generation}` !==
          (await tx.durableJob.findUniqueOrThrow({ where: { id: jobId } }))
            .dedupeKey
      ) {
        await tx.durableJob.update({
          where: { id: jobId },
          data: { status: 'DONE' },
        });
        return null;
      }
      return draft;
    });
    if (!claimed) return;
    const actor = {
      accountId: claimed.accountId,
      sessionId: claimed.originSessionId,
    } as AuthorizedAccountActor;
    let content: VocabularyContent | null = null;
    let failureCode: string | null = null;
    try {
      const source = await this.camera.selectedSource(
        actor,
        claimed.sourceRequestRef,
        claimed.contextVersion,
        claimed.sourceCandidateRef,
      );
      content = await this.generator.generate({
        accountId: claimed.accountId,
        environmentId: claimed.environmentId,
        requestId: claimed.sourceRequestRef,
        originSessionId: claimed.originSessionId,
        contextVersion: claimed.contextVersion,
        language: claimed.languageCode as LearningLanguage,
        candidateId: claimed.sourceCandidateRef,
        sourceInstanceKey: source.instanceKey,
        sourceLabel: claimed.sourceLabel,
        sourceBox: source.box,
        orientedJpeg: source.orientedJpeg,
      });
      if (
        validateVocabularyContent(
          claimed.languageCode as LearningLanguage,
          content,
        ).length
      )
        throw new Error('CONTENT_INVALID');
    } catch (error) {
      failureCode =
        error instanceof Error && error.message === 'CONTENT_INVALID'
          ? 'CONTENT_INVALID'
          : 'GENERATION_UNAVAILABLE';
    }
    await this.prisma.$transaction(async (tx) => {
      const current = await tx.vocabularyDraft.findUnique({
        where: { id: draftId },
      });
      const job = await tx.durableJob.findUnique({ where: { id: jobId } });
      if (
        !current ||
        current.status !== 'GENERATING' ||
        current.generation !== claimed.generation ||
        job?.status !== 'RUNNING'
      ) {
        await tx.durableJob.updateMany({
          where: { id: jobId, status: 'RUNNING' },
          data: { status: 'DONE' },
        });
        return;
      }
      let contextValid = true;
      try {
        await this.environments.assertActiveContextInTransaction(
          tx,
          actor,
          current.environmentId,
          current.contextVersion,
        );
        await this.camera.selectedSourceInTransaction(
          tx,
          actor,
          current.sourceRequestRef,
          current.contextVersion,
          current.sourceCandidateRef,
        );
      } catch {
        contextValid = false;
      }
      if (!contextValid)
        await tx.vocabularyDraft.update({
          where: { id: current.id },
          data: {
            status: 'INVALIDATED',
            failureCode: 'DRAFT_INVALIDATED',
            version: { increment: 1 },
          },
        });
      else if (failureCode || !content)
        await tx.vocabularyDraft.update({
          where: { id: current.id },
          data: {
            status: 'FAILED',
            failureCode: failureCode ?? 'GENERATION_UNAVAILABLE',
            version: { increment: 1 },
          },
        });
      else
        await tx.vocabularyDraft.update({
          where: { id: current.id },
          data: {
            status: 'READY',
            failureCode: null,
            version: { increment: 1 },
            term: content.term,
            termKey: foldText17(content.term.trim()),
            meaningVi: content.meaningVi,
            exampleTarget: content.exampleTarget,
            exampleVi: content.exampleVi,
            readingText: content.readingText ?? null,
            readingKind: content.readingKind ?? null,
            partOfSpeech: content.partOfSpeech ?? null,
            contentVersion: content.contentVersion,
            audioContentVersion: content.audioContentVersion ?? null,
          },
        });
      await tx.durableJob.updateMany({
        where: { id: jobId, status: 'RUNNING' },
        data: { status: 'DONE', lastErrorCode: failureCode },
      });
    });
  }
}
