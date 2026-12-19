import { Injectable } from '@nestjs/common';
import type { Prisma } from '../../platform/persistence/generated/client';
import { LearningCalendarService } from './learning-calendar.service';
import { projectItem } from './domain/progress-policy';
import type { VocabularyStatus } from './domain/progress-policy';
import { ProgressError } from './progress.error';

export interface PracticeProgressResult {
  learningDayId: string;
  distinctItemsToday: number;
  xpToday: number;
  goalCompleted: boolean;
  vocabularyStatus: string;
  nextDueOrdinal: string | null;
}

@Injectable()
export class PracticeProgressService {
  constructor(private readonly calendar: LearningCalendarService) {}

  async removeAccountCalendarInTransaction(tx: Prisma.TransactionClient, accountId: string): Promise<void> {
    await tx.learningDay.deleteMany({ where: { accountId } });
    await tx.learningCalendar.deleteMany({ where: { accountId } });
  }

  async removeEnvironmentInTransaction(tx: Prisma.TransactionClient, environmentId: string): Promise<string[]> {
    const days = await tx.environmentDay.findMany({ where: { environmentId }, select: { learningDayId: true } });
    await tx.dailyItemCredit.deleteMany({ where: { environmentId } });
    await tx.vocabularyProgress.deleteMany({ where: { environmentId } });
    await tx.environmentDay.deleteMany({ where: { environmentId } });
    await tx.environmentGoal.deleteMany({ where: { environmentId } });
    return days.map((day) => day.learningDayId);
  }

  async removeOrphanLearningDaysInTransaction(tx: Prisma.TransactionClient, accountId: string, candidateIds: readonly string[]): Promise<void> {
    if (!candidateIds.length) return;
    await tx.learningDay.deleteMany({ where: { id: { in: [...new Set(candidateIds)] }, accountId,
      environmentDays: { none: {} }, assessments: { none: {} }, notificationInbox: { none: {} } } });
  }

  async removeCurrentItemInTransaction(tx: Prisma.TransactionClient, environmentId: string, itemId: string): Promise<void> {
    await tx.vocabularyProgress.deleteMany({ where: { environmentId, vocabularyItemId: itemId } });
  }

  async readItemStateInTransaction(tx: Prisma.TransactionClient, accountId: string, environmentId: string, itemId: string, materialVersion: number): Promise<{ status: VocabularyStatus; reviewDue: boolean; nextDueOrdinal: string | null }> {
    const ordinal = await this.calendar.currentOrdinalForReadInTransaction(tx, accountId);
    const progress = await tx.vocabularyProgress.findUnique({ where: { vocabularyItemId: itemId } });
    if (!progress) return { status: 'NOT_STUDIED', reviewDue: false, nextDueOrdinal: null };
    if (progress.environmentId !== environmentId || progress.materialVersion !== materialVersion)
      return { status: 'NEEDS_REVIEW', reviewDue: true, nextDueOrdinal: ordinal.toString() };
    const reviewDue = progress.nextDueOrdinal !== null && progress.nextDueOrdinal <= ordinal;
    return { status: reviewDue ? 'NEEDS_REVIEW' : progress.status as VocabularyStatus, reviewDue, nextDueOrdinal: progress.nextDueOrdinal?.toString() ?? null };
  }

  async markMaterialChangeInTransaction(tx: Prisma.TransactionClient, accountId: string, environmentId: string, itemId: string, materialVersion: number): Promise<void> {
    const day = await this.calendar.currentDayInTransaction(tx, accountId);
    await tx.vocabularyProgress.upsert({ where: { vocabularyItemId: itemId }, create: {
      vocabularyItemId: itemId, environmentId, materialVersion, status: 'NEEDS_REVIEW', nextDueOrdinal: day.ordinal,
    }, update: {
      materialVersion, status: 'NEEDS_REVIEW', nextDueOrdinal: day.ordinal, version: { increment: 1 },
    } });
  }

  async acceptInTransaction(
    tx: Prisma.TransactionClient,
    input: {
      accountId: string;
      environmentId: string;
      itemId: string;
      assessmentId: string;
      materialVersion: number;
      replacement: boolean;
    },
  ): Promise<PracticeProgressResult> {
    const day = await this.calendar.currentDayInTransaction(
      tx,
      input.accountId,
    );
    const original = input.replacement
      ? await tx.studyAssessment.findUnique({
          where: { id: input.assessmentId },
          select: { learningDayId: true },
        })
      : null;
    if (input.replacement && !original)
      throw new ProgressError('ASSESSMENT_UNAVAILABLE');
    const goal = await tx.environmentGoal.findUnique({
      where: { environmentId: input.environmentId },
    });
    if (!goal) throw new ProgressError('GOAL_UNAVAILABLE');
    const dayKey = {
      environmentId: input.environmentId,
      learningDayId: original?.learningDayId ?? day.id,
    };
    const environmentDay = input.replacement
      ? await tx.environmentDay.findUnique({
          where: { environmentId_learningDayId: dayKey },
        })
      : await tx.environmentDay.upsert({
          where: { environmentId_learningDayId: dayKey },
          create: {
            accountId: input.accountId,
            ...dayKey,
            goalTarget: goal.currentGoal,
          },
          update: {},
        });
    let distinct = environmentDay?.distinctPracticedCount ?? 0;
    let xp = environmentDay?.xpTotal ?? 0;
    if (!input.replacement) {
      if (!environmentDay) throw new ProgressError('ENVIRONMENT_DAY_MISSING');
      const credited = await tx.dailyItemCredit.findUnique({
        where: {
          environmentDayId_vocabularyItemId: {
            environmentDayId: environmentDay.id,
            vocabularyItemId: input.itemId,
          },
        },
      });
      if (!credited) {
        const award = xp < 100 ? 5 : 0;
        await tx.dailyItemCredit.create({
          data: {
            environmentDayId: environmentDay.id,
            environmentId: input.environmentId,
            vocabularyItemId: input.itemId,
            sourceAssessmentId: input.assessmentId,
            xpAwarded: award,
          },
        });
        distinct += 1;
        xp += award;
        await tx.environmentDay.update({
          where: { id: environmentDay.id },
          data: {
            distinctPracticedCount: distinct,
            xpTotal: xp,
            goalCompletedAt:
              distinct >= environmentDay.goalTarget &&
              !environmentDay.goalCompletedAt
                ? new Date()
                : environmentDay.goalCompletedAt,
            version: { increment: 1 },
          },
        });
      }
    }
    const results = await tx.studyAssessment.findMany({
      where: {
        environmentId: input.environmentId,
        question: { vocabularyItemId: input.itemId },
      },
      include: {
        learningDay: { select: { ordinal: true } },
        question: { select: { itemMaterialVersion: true } },
      },
      orderBy: { originalSequence: 'asc' },
    });
    const projection = projectItem(
      results.map((result) => ({
        id: result.id,
        originalSequence: result.originalSequence,
        dayOrdinal: result.learningDay.ordinal,
        materialVersion: result.question.itemMaterialVersion,
        outcome: result.effectiveKind as 'POSITIVE' | 'NEGATIVE',
      })),
      input.materialVersion,
      day.ordinal,
    );
    const latest = results.at(-1);
    await tx.vocabularyProgress.upsert({
      where: { vocabularyItemId: input.itemId },
      create: {
        vocabularyItemId: input.itemId,
        environmentId: input.environmentId,
        materialVersion: input.materialVersion,
        status: projection.status,
        nextDueOrdinal: projection.dueOrdinal,
        lastResultId: latest?.id ?? null,
      },
      update: {
        materialVersion: input.materialVersion,
        status: projection.status,
        nextDueOrdinal: projection.dueOrdinal,
        lastResultId: latest?.id ?? null,
        version: { increment: 1 },
      },
    });
    return {
      learningDayId: original?.learningDayId ?? day.id,
      distinctItemsToday: distinct,
      xpToday: xp,
      goalCompleted:
        distinct >= (environmentDay?.goalTarget ?? goal.currentGoal),
      vocabularyStatus: projection.status,
      nextDueOrdinal: projection.dueOrdinal?.toString() ?? null,
    };
  }
}
