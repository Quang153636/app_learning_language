import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../platform/persistence/prisma.service';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';
import { PracticeProgressService } from '../progress/practice-progress.service';
import { LearningCalendarService } from '../progress/learning-calendar.service';
import { StudyError } from './study.error';
import type { AssessmentResponse } from './study-http.dto';
import { StudyService } from './study.service';

@Injectable()
export class StudyAssessmentService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly study: StudyService,
    private readonly practice: PracticeProgressService,
    private readonly calendar: LearningCalendarService,
  ) {}
  async assessFlashcard(
    actor: AuthorizedAccountActor,
    id: string,
    questionId: string,
    contextVersion: bigint,
    input: { rating: 'REMEMBERED' | 'NOT_REMEMBERED'; expectedVersion: number },
  ): Promise<AssessmentResponse> {
    return this.prisma.$transaction(async (tx) => {
      await this.lockStudySource(tx, id);
      const session = await this.study.readInTransaction(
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
      if (question.status === 'INVALID')
        throw new StudyError('QUESTION_INVALIDATED');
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

  async assessQuiz(
    actor: AuthorizedAccountActor,
    id: string,
    questionId: string,
    contextVersion: bigint,
    input: { optionId: string; expectedVersion: number },
  ): Promise<AssessmentResponse> {
    return this.prisma.$transaction(async (tx) => {
      await this.lockStudySource(tx, id);
      const session = await this.study.readInTransaction(
        tx,
        actor,
        id,
        contextVersion,
      );
      if (session.status !== 'ACTIVE' || session.mode !== 'QUIZ')
        throw new StudyError('STUDY_INVALIDATED');
      const question = await tx.studyQuestion.findFirst({
        where: { id: questionId, sessionId: id },
        include: { options: true, assessment: true },
      });
      if (!question) throw new StudyError('QUESTION_UNAVAILABLE');
      if (question.status === 'INVALID')
        throw new StudyError('QUESTION_INVALIDATED');
      const selected = question.options.find(
        (option) => option.id === input.optionId,
      );
      const correct = question.options.find((option) => option.isCorrect);
      if (
        !selected ||
        !correct ||
        question.options.length < 2 ||
        question.options.length > 4
      )
        throw new StudyError('OPTION_INVALID');
      const existing = question.assessment;
      if (existing) {
        if (existing.selectedOptionId !== selected.id)
          throw new StudyError('VERSION_CONFLICT');
        const [state, projection] = await Promise.all([
          tx.environmentDay.findUnique({
            where: {
              environmentId_learningDayId: {
                environmentId: session.environmentId,
                learningDayId: existing.learningDayId,
              },
            },
          }),
          tx.vocabularyProgress.findUnique({
            where: { vocabularyItemId: question.vocabularyItemId },
          }),
        ]);
        if (!state || !projection) throw new StudyError('PROGRESS_UNAVAILABLE');
        return {
          assessmentId: existing.id,
          questionId,
          learningDayId: existing.learningDayId,
          originalOrder: existing.originalSequence.toString(),
          effectiveResult: existing.effectiveKind as 'POSITIVE' | 'NEGATIVE',
          version: existing.version,
          selectedOptionId: selected.id,
          correctOptionId: correct.id,
          correctAnswer: question.back,
          isCorrect: selected.isCorrect,
          progress: {
            distinctItemsToday: state.distinctPracticedCount,
            xpToday: state.xpTotal,
            goalCompleted: !!state.goalCompletedAt,
            vocabularyStatus: projection.status,
            nextDueOrdinal: projection.nextDueOrdinal?.toString() ?? null,
          },
        };
      }
      if (
        input.expectedVersion !== question.version ||
        question.status !== 'FROZEN'
      )
        throw new StudyError('VERSION_CONFLICT');
      const changed = await tx.studyQuestion.updateMany({
        where: {
          id: questionId,
          status: 'FROZEN',
          version: input.expectedVersion,
        },
        data: { status: 'ANSWERED', version: { increment: 1 } },
      });
      if (changed.count !== 1) throw new StudyError('VERSION_CONFLICT');
      const day = await this.calendar.currentDayInTransaction(
        tx,
        actor.accountId,
      );
      const previous = await tx.studyAssessment.count({
        where: { accountId: actor.accountId },
      });
      const assessment = await tx.studyAssessment.create({
        data: {
          questionId,
          accountId: actor.accountId,
          environmentId: session.environmentId,
          learningDayId: day.id,
          originalSequence: BigInt(previous + 1),
          effectiveKind: selected.isCorrect ? 'POSITIVE' : 'NEGATIVE',
          selectedOptionId: selected.id,
        },
      });
      const progress = await this.practice.acceptInTransaction(tx, {
        accountId: actor.accountId,
        environmentId: session.environmentId,
        itemId: question.vocabularyItemId,
        assessmentId: assessment.id,
        materialVersion: question.itemMaterialVersion,
        replacement: false,
      });
      return {
        assessmentId: assessment.id,
        questionId,
        learningDayId: assessment.learningDayId,
        originalOrder: assessment.originalSequence.toString(),
        effectiveResult: assessment.effectiveKind as 'POSITIVE' | 'NEGATIVE',
        version: assessment.version,
        selectedOptionId: selected.id,
        correctOptionId: correct.id,
        correctAnswer: question.back,
        isCorrect: selected.isCorrect,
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

  private async lockStudySource(tx: import('../../platform/persistence/generated/client').Prisma.TransactionClient, id: string): Promise<void> {
    const row = await tx.studySession.findUnique({ where: { id }, select: { environmentId: true } });
    if (row) await this.study.lockSourceInTransaction(tx, row.environmentId);
  }
}
