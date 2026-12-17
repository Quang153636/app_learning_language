import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../platform/persistence/prisma.service';
import { EnvironmentService } from '../learning-environment/environment.service';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';
import { LearningCalendarService } from './learning-calendar.service';
import { ProgressError } from './progress.error';
import { projectStreak } from './domain/progress-policy';

export type StatisticsRange = 'day' | 'week' | 'overall';
export interface ProgressStatistics {
  environmentId: string;
  range: StatisticsRange;
  fromLearningDayId: string | null;
  toLearningDayId: string;
  savedItems: number;
  distinctPracticedItems: number;
  totalAttempts: number;
  xpEarned: number;
  completedGoalDays: number;
  streak: { current: number; longest: number; atRisk: boolean };
  dueCount: number;
  vocabularyStates: {
    NOT_STUDIED: number;
    LEARNING: number;
    NEEDS_REVIEW: number;
    MASTERED: number;
  };
  flashcard: { remembered: number; notRemembered: number };
  quiz: { correct: number; incorrect: number };
  days: Array<{
    learningDayId: string;
    ordinal: string;
    calendarLabel: string;
    distinctItems: number;
    attempts: number;
    xp: number;
    goalCompleted: boolean;
  }>;
}

function mondayOf(label: string): string {
  const day = new Date(`${label}T00:00:00.000Z`);
  day.setUTCDate(day.getUTCDate() - ((day.getUTCDay() + 6) % 7));
  return day.toISOString().slice(0, 10);
}

@Injectable()
export class ProgressStatisticsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly environments: EnvironmentService,
    private readonly calendar: LearningCalendarService,
  ) {}

  async read(
    actor: AuthorizedAccountActor,
    environmentId: string,
    contextVersion: bigint,
    range: StatisticsRange,
  ): Promise<ProgressStatistics> {
    if (!['day', 'week', 'overall'].includes(range))
      throw new ProgressError('RANGE_INVALID');
    return this.prisma.$transaction(async (tx) => {
      await this.environments.assertActiveContextInTransaction(
        tx,
        actor,
        environmentId,
        contextVersion,
      );
      const current = await this.calendar.currentDayInTransaction(
        tx,
        actor.accountId,
      );
      const currentRow = await tx.learningDay.findUniqueOrThrow({
        where: { id: current.id },
      });
      const monday = mondayOf(currentRow.calendarLabel);
      const days = await tx.learningDay.findMany({
        where: {
          accountId: actor.accountId,
          ordinal: { lte: current.ordinal },
          ...(range === 'day'
            ? { id: current.id }
            : range === 'week'
              ? {
                  calendarLabel: { gte: monday, lte: currentRow.calendarLabel },
                }
              : {}),
        },
        orderBy: { ordinal: 'asc' },
      });
      const ids = days.map((day) => day.id);
      const [savedItems, allEnvironmentDays, assessments] = await Promise.all([
        tx.vocabularyItem.findMany({
          where: { accountId: actor.accountId, environmentId, deletedAt: null },
          select: {
            materialVersion: true,
            progress: {
              select: {
                materialVersion: true,
                status: true,
                nextDueOrdinal: true,
              },
            },
          },
        }),
        tx.environmentDay.findMany({
          where: { environmentId },
          include: { learningDay: { select: { ordinal: true } } },
        }),
        tx.studyAssessment.findMany({
          where: {
            accountId: actor.accountId,
            environmentId,
            learningDayId: { in: ids },
          },
          select: {
            learningDayId: true,
            effectiveKind: true,
            rating: true,
            question: {
              select: {
                vocabularyItemId: true,
                session: { select: { mode: true } },
              },
            },
          },
        }),
      ]);
      const environmentDays = allEnvironmentDays.filter((row) =>
        ids.includes(row.learningDayId),
      );
      const dayState = new Map(
        environmentDays.map((row) => [row.learningDayId, row]),
      );
      const attempts = new Map<string, number>();
      const distinct = new Set<string>();
      const flashcard = { remembered: 0, notRemembered: 0 };
      const quiz = { correct: 0, incorrect: 0 };
      for (const result of assessments) {
        attempts.set(
          result.learningDayId,
          (attempts.get(result.learningDayId) ?? 0) + 1,
        );
        distinct.add(result.question.vocabularyItemId);
        if (result.question.session.mode === 'QUIZ') {
          if (result.effectiveKind === 'POSITIVE') quiz.correct++;
          else quiz.incorrect++;
        } else if (result.rating === 'REMEMBERED') flashcard.remembered++;
        else if (result.rating === 'NOT_REMEMBERED') flashcard.notRemembered++;
      }
      const vocabularyStates = {
        NOT_STUDIED: 0,
        LEARNING: 0,
        NEEDS_REVIEW: 0,
        MASTERED: 0,
      };
      let dueCount = 0;
      for (const item of savedItems) {
        const progress = item.progress;
        const changed =
          !!progress && progress.materialVersion !== item.materialVersion;
        const due =
          changed ||
          !!(
            progress?.nextDueOrdinal !== null &&
            progress?.nextDueOrdinal !== undefined &&
            progress.nextDueOrdinal <= current.ordinal
          );
        if (due) dueCount++;
        const status =
          changed || due ? 'NEEDS_REVIEW' : (progress?.status ?? 'NOT_STUDIED');
        if (status in vocabularyStates)
          vocabularyStates[status as keyof typeof vocabularyStates]++;
      }
      const streak = projectStreak(
        allEnvironmentDays.map((row) => ({
          ordinal: row.learningDay.ordinal,
          completed: row.goalCompletedAt !== null,
        })),
        current.ordinal,
      );
      return {
        environmentId,
        range,
        fromLearningDayId: days[0]?.id ?? null,
        toLearningDayId: current.id,
        savedItems: savedItems.length,
        distinctPracticedItems: distinct.size,
        totalAttempts: assessments.length,
        xpEarned: environmentDays.reduce((sum, row) => sum + row.xpTotal, 0),
        completedGoalDays: environmentDays.filter(
          (row) => row.goalCompletedAt !== null,
        ).length,
        streak,
        dueCount,
        vocabularyStates,
        flashcard,
        quiz,
        days: days.map((day) => ({
          learningDayId: day.id,
          ordinal: day.ordinal.toString(),
          calendarLabel: day.calendarLabel,
          distinctItems: dayState.get(day.id)?.distinctPracticedCount ?? 0,
          attempts: attempts.get(day.id) ?? 0,
          xp: dayState.get(day.id)?.xpTotal ?? 0,
          goalCompleted:
            dayState.get(day.id)?.goalCompletedAt !== null &&
            !!dayState.get(day.id),
        })),
      };
    });
  }
}
