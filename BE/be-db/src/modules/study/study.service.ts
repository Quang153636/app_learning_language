import { Injectable } from '@nestjs/common';
import { createHash } from 'node:crypto';
import { PrismaService } from '../../platform/persistence/prisma.service';
import type { Prisma } from '../../platform/persistence/generated/client';
import { EnvironmentService } from '../learning-environment/environment.service';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';
import { planFlashcards, type StudyCandidate } from './domain/flashcard-plan';
import { planQuiz } from './domain/quiz-plan';
import { StudyError } from './study.error';
import type {
  StudyQuestionResponse,
  StudySessionResponse,
} from './study-http.dto';

@Injectable()
export class StudyService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly environments: EnvironmentService,
  ) {}

  async lockSourceInTransaction(tx: Prisma.TransactionClient, environmentId: string): Promise<void> {
    await tx.$executeRaw`SELECT pg_advisory_xact_lock(hashtext('study-source-env'), hashtext(${environmentId}))`;
  }

  async removeEnvironmentInTransaction(tx: Prisma.TransactionClient, environmentId: string): Promise<string[]> {
    const assessments = await tx.studyAssessment.findMany({ where: { environmentId }, select: { learningDayId: true } });
    await tx.studyAssessment.deleteMany({ where: { environmentId } });
    await tx.studyOption.deleteMany({ where: { environmentId } });
    await tx.studyQuestion.deleteMany({ where: { environmentId } });
    await tx.studySession.deleteMany({ where: { environmentId } });
    return assessments.map((assessment) => assessment.learningDayId);
  }

  async redactItemInTransaction(tx: Prisma.TransactionClient, environmentId: string, itemId: string): Promise<void> {
    await tx.studyQuestion.updateMany({ where: { environmentId, vocabularyItemId: itemId }, data: {
      front: '', back: '', readingText: null, exampleTarget: null, exampleVi: null,
    } });
    await tx.studyOption.updateMany({ where: { environmentId, sourceItemId: itemId }, data: { text: '' } });
    await tx.studyOption.updateMany({ where: { environmentId, question: { vocabularyItemId: itemId } }, data: { text: '' } });
    await tx.studyQuestion.updateMany({ where: { environmentId, status: { in: ['FROZEN', 'REVEALED'] }, OR: [
      { vocabularyItemId: itemId }, { options: { some: { sourceItemId: itemId } } },
    ] }, data: { status: 'INVALID', version: { increment: 1 } } });
  }

  async invalidateCollectionInTransaction(tx: Prisma.TransactionClient, environmentId: string, collectionId: string): Promise<void> {
    const sessions = await tx.studySession.findMany({ where: { environmentId, sourceCollectionId: collectionId, status: { in: ['ACTIVE', 'PAUSED'] } }, select: { id: true } });
    if (!sessions.length) return;
    const ids = sessions.map((session) => session.id);
    await tx.studyQuestion.updateMany({ where: { sessionId: { in: ids }, status: { in: ['FROZEN', 'REVEALED'] } }, data: { status: 'INVALID', version: { increment: 1 } } });
    await tx.studySession.updateMany({ where: { id: { in: ids }, status: { in: ['ACTIVE', 'PAUSED'] } }, data: { status: 'INVALID', endedAt: new Date(), version: { increment: 1 } } });
  }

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
      await this.lockSourceInTransaction(tx, environmentId);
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
      const candidates = rows.map((row): StudyCandidate => ({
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
      }));
      const quizPool =
        input.mode === 'QUIZ' && input.collectionId
          ? await tx.vocabularyItem.findMany({
              where: {
                accountId: actor.accountId,
                environmentId,
                deletedAt: null,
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
              },
              take: 5001,
            })
          : candidates;
      if (quizPool.length > 5000) throw new StudyError('SOURCE_TOO_BROAD');
      const cards =
        input.mode === 'QUIZ'
          ? planQuiz(
              environmentId,
              candidates,
              quizPool.map((row) => ({
                ...row,
                lastReviewedAt: null,
              })),
            )
          : planFlashcards(environmentId, candidates);
      if (!cards.length)
        throw new StudyError(
          input.mode === 'QUIZ' ? 'QUESTION_UNAVAILABLE' : 'SOURCE_EMPTY',
        );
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
              vocabularyItemId: card.itemId,
              itemMaterialVersion: card.materialVersion,
              sequence: index + 1,
              front: card.front,
              back: card.back,
              readingText: 'direction' in card ? null : card.readingText,
              exampleTarget: 'direction' in card ? null : card.exampleTarget,
              exampleVi: 'direction' in card ? null : card.exampleVi,
              quizDirection: 'direction' in card ? card.direction : null,
              ...('direction' in card
                ? {
                    options: {
                      create: card.options.map((option) => ({
                        sourceItemId: option.sourceItemId,
                        sourceMaterialVersion: option.sourceMaterialVersion,
                        position: option.position,
                        text: option.text,
                        isCorrect: option.correct,
                      })),
                    },
                  }
                : {}),
            })),
          },
        },
        include: {
          questions: {
            include: {
              options: { orderBy: { position: 'asc' } },
              assessment: true,
            },
            orderBy: { sequence: 'asc' },
          },
        },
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
      if (study.status !== 'ACTIVE' || study.mode !== 'FLASHCARD')
        throw new StudyError('STUDY_INVALIDATED');
      const question = await tx.studyQuestion.findFirst({
        where: { id: questionId, sessionId: id },
      });
      if (!question) throw new StudyError('QUESTION_UNAVAILABLE');
      if (question.status === 'INVALID')
        throw new StudyError('QUESTION_INVALIDATED');
      if (question.version !== expectedVersion)
        throw new StudyError('VERSION_CONFLICT');
      if (question.revealedAt)
        return this.mapQuestion({ ...question, options: [], assessment: null });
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
      return this.mapQuestion({ ...updated, options: [], assessment: null });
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
      const rememberedCount = study.questions.filter(
        (question) => question.assessment?.rating === 'REMEMBERED',
      ).length;
      const notRememberedCount = study.questions.filter(
        (question) => question.assessment?.rating === 'NOT_REMEMBERED',
      ).length;
      const correctCount =
        study.mode === 'QUIZ'
          ? study.questions.filter(
              (question) => question.assessment?.effectiveKind === 'POSITIVE',
            ).length
          : 0;
      const incorrectCount =
        study.mode === 'QUIZ'
          ? study.questions.filter(
              (question) => question.assessment?.effectiveKind === 'NEGATIVE',
            ).length
          : 0;
      const skippedCount = study.questions.filter(
        (question) => question.status === 'INVALID',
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
        rememberedCount,
        notRememberedCount,
        correctCount,
        incorrectCount,
        skippedCount,
      };
    });
  }

  async resume(
    actor: AuthorizedAccountActor,
    id: string,
    contextVersion: bigint,
    expectedVersion: number,
  ): Promise<StudySessionResponse> {
    return this.prisma.$transaction(async (tx) => {
      const projection = await this.readInTransaction(
        tx,
        actor,
        id,
        contextVersion,
      );
      if (projection.status !== 'PAUSED')
        throw new StudyError('STUDY_INVALIDATED');
      const changed = await tx.studySession.updateMany({
        where: {
          id,
          accountId: actor.accountId,
          originSessionId: actor.sessionId,
          contextVersion,
          status: 'PAUSED',
          version: expectedVersion,
        },
        data: { status: 'ACTIVE', version: { increment: 1 } },
      });
      if (changed.count !== 1) throw new StudyError('VERSION_CONFLICT');
      return { ...projection, status: 'ACTIVE', version: expectedVersion + 1 };
    });
  }

  async readInTransaction(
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
      include: {
        questions: {
          include: {
            options: { orderBy: { position: 'asc' } },
            assessment: true,
          },
          orderBy: { sequence: 'asc' },
        },
      },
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
    if (
      study.sourceCollectionId &&
      (study.status === 'ACTIVE' || study.status === 'PAUSED')
    ) {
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
    const allItemIds = [
      ...new Set([
        ...itemIds,
        ...study.questions.flatMap((question) =>
          question.options.map((option) => option.sourceItemId),
        ),
      ]),
    ];
    const liveItems = await tx.vocabularyItem.findMany({
      where: {
        id: { in: allItemIds },
        accountId: actor.accountId,
        environmentId: study.environmentId,
        deletedAt: null,
      },
      select: { id: true, materialVersion: true },
    });
    const liveVersions = new Map(
      liveItems.map((item) => [item.id, item.materialVersion]),
    );
    let membershipIds: Set<string> | null = null;
    if (study.sourceCollectionId) {
      const memberships = await tx.collectionMembership.findMany({
        where: {
          collectionId: study.sourceCollectionId,
          vocabularyItemId: { in: itemIds },
        },
        select: { vocabularyItemId: true },
      });
      membershipIds = new Set(memberships.map((row) => row.vocabularyItemId));
    }
    for (const question of study.questions) {
      if (study.status !== 'ACTIVE' && study.status !== 'PAUSED') break;
      if (question.status === 'ANSWERED' || question.status === 'INVALID')
        continue;
      if (
        liveVersions.get(question.vocabularyItemId) !==
          question.itemMaterialVersion ||
        question.options.some(
          (option) =>
            liveVersions.get(option.sourceItemId) !==
            option.sourceMaterialVersion,
        ) ||
        (membershipIds !== null &&
          !membershipIds.has(question.vocabularyItemId))
      ) {
        await tx.studyQuestion.updateMany({
          where: { id: question.id, status: { in: ['FROZEN', 'REVEALED'] } },
          data: { status: 'INVALID', version: { increment: 1 } },
        });
        question.status = 'INVALID';
        question.version++;
      }
    }
    if (
      (study.status === 'ACTIVE' || study.status === 'PAUSED') &&
      study.questions.every((question) => question.status === 'INVALID')
    ) {
      await tx.studySession.update({
        where: { id: study.id },
        data: {
          status: 'INVALID',
          endedAt: new Date(),
          version: { increment: 1 },
        },
      });
      study.status = 'INVALID';
      study.version++;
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
      status: string;
      quizDirection: string | null;
      options: Array<{
        id: string;
        text: string;
        isCorrect: boolean;
        position: number;
      }>;
      assessment: {
        selectedOptionId: string | null;
        effectiveKind: string;
      } | null;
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
    status: string;
    quizDirection: string | null;
    options: Array<{
      id: string;
      text: string;
      isCorrect: boolean;
      position: number;
    }>;
    assessment: {
      selectedOptionId: string | null;
      effectiveKind: string;
    } | null;
  }): StudyQuestionResponse {
    if (question.front === '' && question.back === '') return {
      id: question.id, sequence: question.sequence, front: '', revealed: false, version: question.version, status: question.status,
    };
    if (question.quizDirection) {
      const answered = question.status === 'ANSWERED' && !!question.assessment;
      const correct = question.options.find((option) => option.isCorrect);
      return {
        id: question.id,
        sequence: question.sequence,
        front: question.front,
        revealed: answered,
        version: question.version,
        status: question.status,
        direction: question.quizDirection as
          'TERM_TO_MEANING' | 'MEANING_TO_TERM',
        options: question.options.map(({ id, text }) => ({ id, text })),
        ...(answered && correct
          ? {
              selectedOptionId: question.assessment!.selectedOptionId,
              correctOptionId: correct.id,
              correctAnswer: question.back,
              isCorrect: question.assessment!.effectiveKind === 'POSITIVE',
            }
          : {}),
      };
    }
    return {
      id: question.id,
      itemId: question.vocabularyItemId,
      sequence: question.sequence,
      front: question.front,
      revealed: question.revealedAt !== null,
      version: question.version,
      status: question.status,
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
