import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../platform/persistence/prisma.service';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';
import { EnvironmentService } from '../learning-environment/environment.service';
import { LearningCalendarService, type LearningDayState } from './learning-calendar.service';
import { projectStreak } from './domain/progress-policy';
import { ProgressError } from './progress.error';
import { AccountAccessService } from '../identity-access/account-access.service';
import type { Prisma } from '../../platform/persistence/generated/client';
import type { EnvironmentSummary } from '../learning-environment/environment.service';

export interface ProgressOverview {
  environmentId: string;
  learningDayId: string;
  learningDayOrdinal: string;
  goalTarget: number;
  pendingGoal: number | null;
  distinctItemsToday: number;
  xpToday: number;
  goalCompleted: boolean;
  streak: { current: number; longest: number; atRisk: boolean };
  dueCount: number;
  vocabularyStates: {
    NOT_STUDIED: number;
    LEARNING: number;
    NEEDS_REVIEW: number;
    MASTERED: number;
  };
}

export interface EnvironmentWithProgress extends EnvironmentSummary {
  progress: ProgressOverview;
}

@Injectable()
export class ProgressOverviewService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly environments: EnvironmentService,
    private readonly calendar: LearningCalendarService,
    private readonly access: AccountAccessService,
  ) {}

  async accountXpByEnvironment(actor: AuthorizedAccountActor): Promise<Map<string, number>> {
    return this.prisma.$transaction(async (tx) => {
      const owned = await this.environments.listOwnedInTransaction(tx, actor);
      if (!owned.length) return new Map();
      const rows = await tx.environmentDay.groupBy({ by: ['environmentId'],
        where: { accountId: actor.accountId, environmentId: { in: owned.map((item) => item.id) } },
        _sum: { xpTotal: true } });
      return new Map(rows.map((row) => [row.environmentId, row._sum.xpTotal ?? 0]));
    });
  }

  async activeOverview(
    actor: AuthorizedAccountActor,
    environmentId: string,
    contextVersion: bigint,
  ): Promise<ProgressOverview> {
    return this.prisma.$transaction(async (tx) => {
      await this.environments.assertActiveContextInTransaction(
        tx,
        actor,
        environmentId,
        contextVersion,
      );
      return this.projectInTransaction(tx, actor, environmentId);
    });
  }

  async reminderReasonsInTransaction(tx: Prisma.TransactionClient, accountId: string, environmentId: string,
    day: LearningDayState): Promise<{ goal: boolean; review: boolean; streak: boolean }> {
    const overview = await this.projectInTransaction(tx, { accountId } as AuthorizedAccountActor, environmentId, day);
    return { goal: !overview.goalCompleted, review: overview.dueCount > 0,
      streak: overview.streak.current > 0 && !overview.goalCompleted };
  }

  async ownedOverview(
    actor: AuthorizedAccountActor,
    environmentId: string,
  ): Promise<ProgressOverview> {
    return this.prisma.$transaction(async (tx) => {
      await this.access.requireActive(tx, actor);
      const owned = await tx.learningEnvironment.findFirst({
        where: {
          id: environmentId,
          accountId: actor.accountId,
          inaccessibleAt: null,
        },
        select: { id: true },
      });
      if (!owned) throw new ProgressError('ENVIRONMENT_UNAVAILABLE');
      return this.projectInTransaction(tx, actor, environmentId);
    });
  }

  async ownedSummaries(
    actor: AuthorizedAccountActor,
  ): Promise<EnvironmentWithProgress[]> {
    return this.prisma.$transaction(async (tx) => {
      const items = await this.environments.listOwnedInTransaction(tx, actor);
      const result: EnvironmentWithProgress[] = [];
      for (const item of items)
        result.push({
          ...item,
          progress: await this.projectInTransaction(tx, actor, item.id),
        });
      return result;
    });
  }

  private async projectInTransaction(
    tx: Prisma.TransactionClient,
    actor: AuthorizedAccountActor,
    environmentId: string,
    dayOverride?: LearningDayState,
  ): Promise<ProgressOverview> {
    const day = dayOverride ?? await this.calendar.currentDayInTransaction(
      tx,
      actor.accountId,
    );
    const goal = await tx.environmentGoal.findUnique({
      where: { environmentId },
    });
    if (!goal) throw new ProgressError('GOAL_UNAVAILABLE');
    const [environmentDay, historicalDays, items] = await Promise.all([
      tx.environmentDay.findUnique({
        where: {
          environmentId_learningDayId: {
            environmentId,
            learningDayId: day.id,
          },
        },
      }),
      tx.environmentDay.findMany({
        where: { environmentId },
        include: { learningDay: { select: { ordinal: true } } },
      }),
      tx.vocabularyItem.findMany({
        where: { accountId: actor.accountId, environmentId, deletedAt: null },
        select: {
          id: true,
          progress: { select: { status: true, nextDueOrdinal: true } },
        },
        take: 5001,
      }),
    ]);
    if (items.length > 5000) throw new ProgressError('QUERY_TOO_BROAD');
    const vocabularyStates = {
      NOT_STUDIED: 0,
      LEARNING: 0,
      NEEDS_REVIEW: 0,
      MASTERED: 0,
    };
    let dueCount = 0;
    for (const item of items) {
      const progress = item.progress;
      if (!progress) {
        vocabularyStates.NOT_STUDIED++;
        continue;
      }
      const due =
        progress.nextDueOrdinal !== null &&
        progress.nextDueOrdinal <= day.ordinal;
      if (due) dueCount++;
      const state = due ? 'NEEDS_REVIEW' : progress.status;
      if (state in vocabularyStates)
        vocabularyStates[state as keyof typeof vocabularyStates]++;
    }
    const streak = projectStreak(
      historicalDays.map((row) => ({
        ordinal: row.learningDay.ordinal,
        completed: row.goalCompletedAt !== null,
      })),
      day.ordinal,
    );
    return {
      environmentId,
      learningDayId: day.id,
      learningDayOrdinal: day.ordinal.toString(),
      goalTarget: environmentDay?.goalTarget ?? goal.currentGoal,
      pendingGoal: goal.pendingGoal,
      distinctItemsToday: environmentDay?.distinctPracticedCount ?? 0,
      xpToday: environmentDay?.xpTotal ?? 0,
      goalCompleted:
        environmentDay?.goalCompletedAt !== null && !!environmentDay,
      streak,
      dueCount,
      vocabularyStates,
    };
  }
}
