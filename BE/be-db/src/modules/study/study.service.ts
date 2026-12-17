import { Injectable } from '@nestjs/common';
import { createHash } from 'node:crypto';
import { PrismaService } from '../../platform/persistence/prisma.service';
import type { Prisma } from '../../platform/persistence/generated/client';
import { EnvironmentService } from '../learning-environment/environment.service';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';
import { planFlashcards, type StudyCandidate } from './domain/flashcard-plan';
import { StudyError } from './study.error';
import type {
  AssessmentResponse,
  StudyQuestionResponse,
  StudySessionResponse,
} from './study-http.dto';
import { PracticeProgressService } from '../progress/practice-progress.service';
import { LearningCalendarService } from '../progress/learning-calendar.service';

@Injectable()
export class StudyService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly environments: EnvironmentService,
    private readonly practice: PracticeProgressService,
    private readonly calendar: LearningCalendarService,
  ) {}

  async start(
    actor: AuthorizedAccountActor,
    environmentId: string,
    contextVersion: bigint,
    input: {
      mode: 'FLASHCARD' | 'QUIZ';
      sourceKind: 'ALL' | 'COLLECTION';
      collectionId?: string;
      requestKey: string;
    },
  ): Promise<StudySessionResponse> {
    if (!actor.sessionId) throw new StudyError('ORIGINAL_SESSION_REQUIRED');
    if (
      !input.requestKey ||
      input.requestKey.length > 200 ||
      Array.from(input.requestKey).some((character) => {
        const code = character.codePointAt(0)!;
        return code < 32 || code === 127;
      })
    )
      throw new StudyError('IDEMPOTENCY_KEY_INVALID');
    if (
      (input.sourceKind === 'ALL' && input.collectionId) ||
      (input.sourceKind === 'COLLECTION' && !input.collectionId)
    )
      throw new StudyError('SOURCE_INVALID');
    if (input.mode !== 'FLASHCARD')
      throw new StudyError('QUESTION_UNAVAILABLE');
    const digest = createHash('sha256')
      .update(
        JSON.stringify({
          environmentId,
          contextVersion: contextVersion.toString(),
          originSessionId: actor.sessionId,
          mode: input.mode,
          sourceKind: input.sourceKind,
          collectionId: input.collectionId ?? null,
        }),
      )
      .digest('hex');
    return this.prisma.$transaction(async (tx) => {
      await this.environments.assertActiveContextInTransaction(
        tx,
        actor,
        environmentId,
        contextVersion,
      );
      const key = {
        scopeKind: 'ACCOUNT',
        scopeId: actor.accountId,
        operationKind: 'START_STUDY',
        requestKey: input.requestKey,
      };
      const receipt = await tx.operationReceipt.findUnique({
        where: { scopeKind_scopeId_operationKind_requestKey: key },
      });
      if (receipt) {
        if (receipt.requestDigest !== digest)
          throw new StudyError('IDEMPOTENCY_KEY_REUSE');
        if (receipt.expiresAt <= new Date() || !receipt.outcomeRef)
          throw new StudyError('RECEIPT_EXPIRED');
        return this.readInTransaction(
          tx,
          actor,
          receipt.outcomeRef,
          contextVersion,
        );
      }
      if (input.collectionId) {
        const group = await tx.collection.findFirst({
          where: {
            id: input.collectionId,
            accountId: actor.accountId,
            environmentId,
            deletedAt: null,
          },
        });
        if (!group) throw new StudyError('SOURCE_UNAVAILABLE');
      }
      const rows = await tx.vocabularyItem.findMany({
        where: {
          accountId: actor.accountId,
          environmentId,
          deletedAt: null,
          ...(input.collectionId
            ? { memberships: { some: { collectionId: input.collectionId } } }
            : {}),
        },
        select: {
          id: true,
          environmentId: true,
          term: true,
          meaningVi: true,
          readingText: true,
          exampleTarget: true,
          exampleVi: true,
          materialVersion: true,
          savedAt: true,
          progress: {
            select: { lastResult: { select: { originalAcceptedAt: true } } },
          },
        },
        take: 5001,
      });
      if (rows.length > 5000) throw new StudyError('SOURCE_TOO_BROAD');
      const cards = planFlashcards(
        environmentId,
        rows.map((row): StudyCandidate => ({
          id: row.id,
          environmentId: row.environmentId,
          term: row.term,
          meaningVi: row.meaningVi,
          readingText: row.readingText,
          exampleTarget: row.exampleTarget,
          exampleVi: row.exampleVi,
          materialVersion: row.materialVersion,
          savedAt: row.savedAt,
          lastReviewedAt: row.progress?.lastResult?.originalAcceptedAt ?? null,
        })),
      );
      if (!cards.length) throw new StudyError('SOURCE_EMPTY');
      const created = await tx.studySession.create({
        data: {
          accountId: actor.accountId,
          environmentId,
          originSessionId: actor.sessionId!,
          contextVersion,
          mode: input.mode,
          sourceKind: input.sourceKind,
          sourceCollectionId: input.collectionId ?? null,
          status: 'ACTIVE',
          questions: {
            create: cards.map((card, index) => ({
              vocabularyItem: {
                connect: {
                  environmentId_id: { environmentId, id: card.itemId },
                },
              },
              itemMaterialVersion: card.materialVersion,
              sequence: index + 1,
              front: card.front,
              back: card.back,
              readingText: card.readingText,
              exampleTarget: card.exampleTarget,
              exampleVi: card.exampleVi,
            })),
          },
        },
        include: { questions: { orderBy: { sequence: 'asc' } } },
      });
      await tx.operationReceipt.create({
        data: {
          ...key,
          requestDigest: digest,
          outcomeRef: created.id,
          status: 'ACCEPTED',
          expiresAt: new Date(Date.now() + 86_400_000),
        },
      });
      return this.mapSession(created);
    });
  }

  async read(
    actor: AuthorizedAccountActor,
    id: string,
    contextVersion: bigint,
  ): Promise<StudySessionResponse> {
    return this.prisma.$transaction((tx) =>
      this.readInTransaction(tx, actor, id, contextVersion),
    );
  }

  async reveal(
    actor: AuthorizedAccountActor,
    id: string,
    questionId: string,
    contextVersion: bigint,
    expectedVersion: number,
  ): Promise<StudyQuestionResponse> {
    return this.prisma.$transaction(async (tx) => {
      const study = await this.readInTransaction(tx, actor, id, contextVersion);
      if (study.status !== 'ACTIVE') throw new StudyError('STUDY_INVALIDATED');
      const question = await tx.studyQuestion.findFirst({
        where: { id: questionId, sessionId: id },
      });
      if (!question) throw new StudyError('QUESTION_UNAVAILABLE');
      if (question.version !== expectedVersion)
        throw new StudyError('VERSION_CONFLICT');
      if (question.revealedAt) return this.mapQuestion(question);
      const source = await tx.vocabularyItem.findFirst({
        where: {
          id: question.vocabularyItemId,
          environmentId: question.environmentId,
          deletedAt: null,
          materialVersion: question.itemMaterialVersion,
        },
      });
      if (!source) throw new StudyError('QUESTION_INVALIDATED');
      if (
        study.sourceCollectionId &&
        !(await tx.collectionMembership.findUnique({
          where: {
            collectionId_vocabularyItemId: {
              collectionId: study.sourceCollectionId,
              vocabularyItemId: question.vocabularyItemId,
            },
          },
        }))
      )
        throw new StudyError('QUESTION_INVALIDATED');
      const updated = await tx.studyQuestion.update({
        where: { id: question.id },
        data: {
          revealedAt: new Date(),
          status: 'REVEALED',
          version: { increment: 1 },
        },
      });
      return this.mapQuestion(updated);
    });
  }

  async assessFlashcard(
    actor: AuthorizedAccountActor,
    id: string,
    questionId: string,
    contextVersion: bigint,
    input: { rating: 'REMEMBERED' | 'NOT_REMEMBERED'; expectedVersion: number },
  ): Promise<AssessmentResponse> {
    return this.prisma.$transaction(async (tx) => {
      const session = await this.readInTransaction(
        tx,
        actor,
        id,
        contextVersion,
      );
      if (session.status !== 'ACTIVE' || session.mode !== 'FLASHCARD')
        throw new StudyError('STUDY_INVALIDATED');
      const question = await tx.studyQuestion.findFirst({
        where: { id: questionId, sessionId: id },
        include: { assessment: true },
      });
      if (!question) throw new StudyError('QUESTION_UNAVAILABLE');
      if (!question.revealedAt) throw new StudyError('REVEAL_REQUIRED');
      const source = await tx.vocabularyItem.findFirst({
        where: {
          id: question.vocabularyItemId,
          environmentId: session.environmentId,
          deletedAt: null,
          materialVersion: question.itemMaterialVersion,
        },
      });
      if (!source) throw new StudyError('QUESTION_INVALIDATED');
      if (
        session.sourceCollectionId &&
        !(await tx.collectionMembership.findUnique({
          where: {
            collectionId_vocabularyItemId: {
              collectionId: session.sourceCollectionId,
              vocabularyItemId: question.vocabularyItemId,
            },
          },
        }))
      )
        throw new StudyError('QUESTION_INVALIDATED');
      const kind = input.rating === 'REMEMBERED' ? 'POSITIVE' : 'NEGATIVE';
      const existing = question.assessment;
      if (existing && existing.version !== input.expectedVersion)
        throw new StudyError('VERSION_CONFLICT');
      if (existing && existing.rating === input.rating) {
        const state = await tx.environmentDay.findUnique({
          where: {
            environmentId_learningDayId: {
              environmentId: session.environmentId,
              learningDayId: existing.learningDayId,
            },
          },
        });
        const projection = await tx.vocabularyProgress.findUnique({
          where: { vocabularyItemId: question.vocabularyItemId },
        });
        if (!state || !projection) throw new StudyError('PROGRESS_UNAVAILABLE');
        return {
          assessmentId: existing.id,
          questionId,
          learningDayId: existing.learningDayId,
          originalOrder: existing.originalSequence.toString(),
          effectiveResult: kind,
          version: existing.version,
          progress: {
            distinctItemsToday: state.distinctPracticedCount,
            xpToday: state.xpTotal,
            goalCompleted: state.goalCompletedAt !== null,
            vocabularyStatus: projection.status,
            nextDueOrdinal: projection.nextDueOrdinal?.toString() ?? null,
          },
        };
      }
      let assessment;
      if (existing) {
        assessment = await tx.studyAssessment.update({
          where: { id: existing.id },
          data: {
            effectiveKind: kind,
            rating: input.rating,
            version: { increment: 1 },
          },
        });
      } else {
        if (input.expectedVersion !== 1)
          throw new StudyError('VERSION_CONFLICT');
        const day = await this.calendar.currentDayInTransaction(
          tx,
          actor.accountId,
        );
        const previous = await tx.studyAssessment.count({
          where: { accountId: actor.accountId },
        });
        assessment = await tx.studyAssessment.create({
          data: {
            questionId,
            accountId: actor.accountId,
            environmentId: session.environmentId,
            learningDayId: day.id,
            originalSequence: BigInt(previous + 1),
            effectiveKind: kind,
            rating: input.rating,
          },
        });
        await tx.studyQuestion.update({
          where: { id: questionId },
          data: { status: 'ANSWERED', version: { increment: 1 } },
        });
      }
      const progress = await this.practice.acceptInTransaction(tx, {
        accountId: actor.accountId,
        environmentId: session.environmentId,
        itemId: question.vocabularyItemId,
        assessmentId: assessment.id,
        materialVersion: question.itemMaterialVersion,
        replacement: !!existing,
      });
      return {
        assessmentId: assessment.id,
        questionId,
        learningDayId: assessment.learningDayId,
        originalOrder: assessment.originalSequence.toString(),
        effectiveResult: kind,
        version: assessment.version,
        progress: {
          distinctItemsToday: progress.distinctItemsToday,
          xpToday: progress.xpToday,
          goalCompleted: progress.goalCompleted,
          vocabularyStatus: progress.vocabularyStatus,
          nextDueOrdinal: progress.nextDueOrdinal,
        },
      };
    });
  }

  async changeStatus(
    actor: AuthorizedAccountActor,
    id: string,
    contextVersion: bigint,
    expectedVersion: number,
    action: 'PAUSE' | 'COMPLETE' | 'ABANDON',
  ): Promise<StudySessionResponse & { assessedCount: number }> {
    return this.prisma.$transaction(async (tx) => {
      const projection = await this.readInTransaction(
        tx,
        actor,
        id,
        contextVersion,
      );
      const study = await tx.studySession.findUnique({
        where: { id },
        include: {
          questions: {
            include: { assessment: true },
            orderBy: { sequence: 'asc' },
          },
        },
      });
      if (!study || study.version !== expectedVersion)
        throw new StudyError('VERSION_CONFLICT');
      if (
        study.status !== 'ACTIVE' &&
        !(study.status === 'PAUSED' && action !== 'PAUSE')
      )
        throw new StudyError('STUDY_INVALIDATED');
      const assessedCount = study.questions.filter(
        (question) => question.assessment !== null,
      ).length;
      if (
        action === 'COMPLETE' &&
        (!assessedCount ||
          study.questions.some(
            (question) =>
              question.assessment === null && question.status !== 'INVALID',
          ))
      )
        throw new StudyError('STUDY_INCOMPLETE');
      const status =
        action === 'PAUSE'
          ? 'PAUSED'
          : action === 'COMPLETE'
            ? 'COMPLETED'
            : 'ABANDONED';
      const updated = await tx.studySession.update({
        where: { id },
        data: {
          status,
          endedAt: status === 'PAUSED' ? null : new Date(),
          version: { increment: 1 },
        },
      });
      return {
        ...projection,
        status: updated.status,
        version: updated.version,
        assessedCount,
      };
    });
  }

  private async readInTransaction(
    tx: Prisma.TransactionClient,
    actor: AuthorizedAccountActor,
    id: string,
    contextVersion: bigint,
  ): Promise<StudySessionResponse> {
    if (!actor.sessionId) throw new StudyError('ORIGINAL_SESSION_REQUIRED');
    const study = await tx.studySession.findFirst({
      where: {
        id,
        accountId: actor.accountId,
        originSessionId: actor.sessionId,
      },
      include: { questions: { orderBy: { sequence: 'asc' } } },
    });
    if (!study) throw new StudyError('STUDY_UNAVAILABLE');
    await this.environments.assertActiveContextInTransaction(
      tx,
      actor,
      study.environmentId,
      contextVersion,
    );
    if (study.contextVersion !== contextVersion)
      throw new StudyError('STUDY_INVALIDATED');
    if (study.sourceCollectionId) {
      const source = await tx.collection.findFirst({
        where: {
          id: study.sourceCollectionId,
          environmentId: study.environmentId,
          deletedAt: null,
        },
      });
      if (!source) throw new StudyError('STUDY_INVALIDATED');
    }
    const itemIds = study.questions.map(
      (question) => question.vocabularyItemId,
    );
    const liveItems = await tx.vocabularyItem.findMany({
      where: {
        id: { in: itemIds },
        accountId: actor.accountId,
        environmentId: study.environmentId,
        deletedAt: null,
      },
      select: { id: true, materialVersion: true },
    });
    const liveVersions = new Map(
      liveItems.map((item) => [item.id, item.materialVersion]),
    );
    if (
      study.questions.some(
        (question) =>
          liveVersions.get(question.vocabularyItemId) !==
          question.itemMaterialVersion,
      )
    )
      throw new StudyError('STUDY_INVALIDATED');
    if (study.sourceCollectionId) {
      const memberships = await tx.collectionMembership.findMany({
        where: {
          collectionId: study.sourceCollectionId,
          vocabularyItemId: { in: itemIds },
        },
        select: { vocabularyItemId: true },
      });
      if (memberships.length !== itemIds.length)
        throw new StudyError('STUDY_INVALIDATED');
    }
    return this.mapSession(study);
  }

  private mapSession(study: {
    id: string;
    environmentId: string;
    mode: string;
    sourceKind: string;
    sourceCollectionId: string | null;
    status: string;
    version: number;
    questions: Array<{
      id: string;
      vocabularyItemId: string;
      sequence: number;
      front: string;
      back: string;
      readingText: string | null;
      exampleTarget: string | null;
      exampleVi: string | null;
      revealedAt: Date | null;
      version: number;
    }>;
  }): StudySessionResponse {
    return {
      id: study.id,
      environmentId: study.environmentId,
      mode: study.mode,
      sourceKind: study.sourceKind,
      sourceCollectionId: study.sourceCollectionId,
      status: study.status,
      version: study.version,
      questions: study.questions.map((question) => this.mapQuestion(question)),
    };
  }

  private mapQuestion(question: {
    id: string;
    vocabularyItemId: string;
    sequence: number;
    front: string;
    back: string;
    readingText: string | null;
    exampleTarget: string | null;
    exampleVi: string | null;
    revealedAt: Date | null;
    version: number;
  }): StudyQuestionResponse {
    return {
      id: question.id,
      itemId: question.vocabularyItemId,
      sequence: question.sequence,
      front: question.front,
      revealed: question.revealedAt !== null,
      version: question.version,
      ...(question.revealedAt
        ? {
            back: question.back,
            readingText: question.readingText,
            exampleTarget: question.exampleTarget,
            exampleVi: question.exampleVi,
          }
        : {}),
    };
  }
}
