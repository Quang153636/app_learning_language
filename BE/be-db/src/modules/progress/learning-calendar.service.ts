import { Inject, Injectable } from '@nestjs/common';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';
import { PrismaService } from '../../platform/persistence/prisma.service';
import { AccountAccessService } from '../identity-access/account-access.service';
import type { DailyGoal } from './goal.service';
import type { Prisma } from '../../platform/persistence/generated/client';
import {
  ordinaryDayAt,
  transitionDayFrom,
  assertValidZone,
} from './domain/day-boundaries';
import { ProgressError } from './progress.error';

export interface LearningDayState {
  id: string;
  ordinal: bigint;
  startsAt: Date;
  endsAt: Date;
  zone: string;
  transition: boolean;
}
export interface LearningCalendarState {
  currentZone: string;
  pendingZone: string | null;
  transitionStartedAt: Date | null;
  transitionEndsAt: Date | null;
  version: number;
  currentDay: LearningDayState | null;
}
export interface GoalChangeState {
  currentGoal: DailyGoal;
  pendingGoal: DailyGoal | null;
  pendingFromOrdinal: bigint | null;
  version: number;
}

export const PROGRESS_CLOCK = Symbol('PROGRESS_CLOCK');

@Injectable()
export class LearningCalendarService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly access: AccountAccessService,
    @Inject(PROGRESS_CLOCK) private readonly clock: () => Date,
  ) {}

  async currentDay(actor: AuthorizedAccountActor): Promise<LearningDayState> {
    return this.prisma.$transaction(async (tx) => {
      await this.access.requireActive(tx, actor);
      return this.openDay(tx, actor.accountId, this.clock());
    });
  }

  async readCalendar(
    actor: AuthorizedAccountActor,
  ): Promise<LearningCalendarState> {
    return this.prisma.$transaction(async (tx) => {
      await this.access.requireActive(tx, actor);
      const calendar = await tx.learningCalendar.findUnique({
        where: { accountId: actor.accountId },
      });
      if (!calendar) throw new ProgressError('CALENDAR_NOT_INITIALIZED');
      const now = this.clock();
      const day = await tx.learningDay.findFirst({
        where: {
          accountId: actor.accountId,
          startsAt: { lte: now },
          endsAt: { gt: now },
        },
      });
      return this.calendarState(calendar, day ? this.dayState(day) : null);
    });
  }

  private calendarState(
    calendar: {
      currentZone: string;
      pendingZone: string | null;
      transitionStartedAt: Date | null;
      version: number;
    },
    currentDay: LearningDayState | null,
  ): LearningCalendarState {
    if (
      (calendar.pendingZone === null) !==
      (calendar.transitionStartedAt === null)
    )
      throw new Error('CALENDAR_INCONSISTENT');
    return {
      currentZone: calendar.currentZone,
      pendingZone: calendar.pendingZone,
      transitionStartedAt: calendar.transitionStartedAt,
      transitionEndsAt:
        calendar.pendingZone && calendar.transitionStartedAt
          ? transitionDayFrom(
              calendar.transitionStartedAt,
              calendar.pendingZone,
            ).endsAt
          : null,
      version: calendar.version,
      currentDay,
    };
  }

  async currentDayInTransaction(
    tx: Prisma.TransactionClient,
    accountId: string,
  ): Promise<LearningDayState> {
    return this.openDay(tx, accountId, this.clock());
  }

  async currentDayAtInTransaction(
    tx: Prisma.TransactionClient,
    accountId: string,
    now: Date,
  ): Promise<LearningDayState> {
    return this.openDay(tx, accountId, now);
  }

  async currentOrdinalForReadInTransaction(
    tx: Prisma.TransactionClient,
    accountId: string,
  ): Promise<bigint> {
    const now = this.clock();
    const calendar = await tx.learningCalendar.findUnique({
      where: { accountId },
    });
    if (!calendar) throw new ProgressError('CALENDAR_MISSING');
    const latest = await tx.learningDay.findFirst({
      where: { accountId },
      orderBy: { ordinal: 'desc' },
    });
    if (latest && now >= latest.startsAt && now < latest.endsAt)
      return latest.ordinal;
    if (latest && now < latest.startsAt)
      throw new ProgressError('CLOCK_BEFORE_CURRENT_DAY');
    let ordinal = latest ? latest.ordinal + 1n : 1n;
    let start = latest
      ? latest.endsAt
      : ordinaryDayAt(now, calendar.currentZone).startsAt;
    let zone = calendar.currentZone;
    let pending = calendar.pendingZone;
    let transitionStart = calendar.transitionStartedAt;
    if (latest?.isTransition && pending) {
      zone = pending;
      pending = null;
      transitionStart = null;
    }
    while (true) {
      const transition =
        pending !== null &&
        transitionStart !== null &&
        start.getTime() === transitionStart.getTime();
      const boundary = transition
        ? transitionDayFrom(start, pending!)
        : ordinaryDayAt(start, zone);
      if (transition && now >= boundary.endsAt) {
        zone = pending!;
        pending = null;
        transitionStart = null;
      }
      if (now < boundary.endsAt) return ordinal;
      start = boundary.endsAt;
      ordinal += 1n;
      if (ordinal > 1000000n) throw new ProgressError('CALENDAR_RANGE_INVALID');
    }
  }

  async changeGoal(
    actor: AuthorizedAccountActor,
    environmentId: string,
    goal: DailyGoal,
    expectedVersion: number,
  ): Promise<GoalChangeState> {
    if (![5, 10, 20].includes(goal)) throw new ProgressError('GOAL_INVALID');
    return this.prisma.$transaction(async (tx) => {
      await this.access.requireActive(tx, actor);
      const day = await this.openDay(tx, actor.accountId, this.clock());
      const environment = await tx.learningEnvironment.findFirst({
        where: {
          id: environmentId,
          accountId: actor.accountId,
          inaccessibleAt: null,
        },
        include: { goal: true },
      });
      if (!environment?.goal)
        throw new ProgressError('ENVIRONMENT_UNAVAILABLE');
      if (environment.goal.version !== expectedVersion)
        throw new ProgressError('GOAL_CONFLICT');
      const pendingGoal = goal === environment.goal.currentGoal ? null : goal;
      const pendingFromOrdinal = pendingGoal === null ? null : day.ordinal + 1n;
      if (
        environment.goal.pendingGoal === pendingGoal &&
        environment.goal.pendingFromOrdinal === pendingFromOrdinal
      ) {
        return this.goalState(environment.goal);
      }
      const updated = await tx.environmentGoal.update({
        where: { environmentId },
        data: { pendingGoal, pendingFromOrdinal, version: { increment: 1 } },
      });
      return this.goalState(updated);
    });
  }

  async changeTimezone(
    actor: AuthorizedAccountActor,
    zone: string,
    expectedVersion: number,
  ): Promise<LearningCalendarState> {
    try {
      assertValidZone(zone);
    } catch {
      throw new ProgressError('ZONE_INVALID');
    }
    return this.prisma.$transaction(async (tx) => {
      await this.access.requireActive(tx, actor);
      const initialized = await tx.learningCalendar.findUnique({
        where: { accountId: actor.accountId },
        select: { accountId: true },
      });
      if (!initialized) throw new ProgressError('CALENDAR_NOT_INITIALIZED');
      const day = await this.openDay(tx, actor.accountId, this.clock());
      const calendar = await tx.learningCalendar.findUnique({
        where: { accountId: actor.accountId },
      });
      if (!calendar) throw new ProgressError('CALENDAR_MISSING');
      if (calendar.version !== expectedVersion)
        throw new ProgressError('CALENDAR_CONFLICT');
      if (calendar.pendingZone)
        throw new ProgressError('TIMEZONE_TRANSITION_PENDING');
      if (calendar.currentZone === zone)
        return this.calendarState(calendar, day);
      const accepted = await tx.learningCalendar.updateMany({
        where: {
          accountId: actor.accountId,
          version: expectedVersion,
          pendingZone: null,
        },
        data: {
          pendingZone: zone,
          transitionStartedAt: day.endsAt,
          version: { increment: 1 },
        },
      });
      if (accepted.count !== 1) throw new ProgressError('CALENDAR_CONFLICT');
      const updated = await tx.learningCalendar.findUniqueOrThrow({
        where: { accountId: actor.accountId },
      });
      return this.calendarState(updated, day);
    });
  }

  private goalState(goal: {
    currentGoal: number;
    pendingGoal: number | null;
    pendingFromOrdinal: bigint | null;
    version: number;
  }): GoalChangeState {
    return {
      currentGoal: goal.currentGoal as DailyGoal,
      pendingGoal: goal.pendingGoal as DailyGoal | null,
      pendingFromOrdinal: goal.pendingFromOrdinal,
      version: goal.version,
    };
  }

  private async openDay(
    tx: Prisma.TransactionClient,
    accountId: string,
    now: Date,
  ): Promise<LearningDayState> {
    const calendar = await tx.learningCalendar.findUnique({
      where: { accountId },
    });
    if (!calendar) throw new ProgressError('CALENDAR_MISSING');
    const latest = await tx.learningDay.findFirst({
      where: { accountId },
      orderBy: { ordinal: 'desc' },
    });
    if (latest && now < latest.endsAt && now >= latest.startsAt)
      return this.dayState(latest);
    if (latest && now < latest.startsAt)
      throw new ProgressError('CLOCK_BEFORE_CURRENT_DAY');

    let ordinal = latest ? latest.ordinal + 1n : 1n;
    let start: Date;
    let zone = calendar.currentZone;
    let pending = calendar.pendingZone;
    let transitionStart = calendar.transitionStartedAt;
    if (latest?.isTransition && now >= latest.endsAt && pending) {
      zone = pending;
      pending = null;
      transitionStart = null;
      await tx.learningCalendar.update({
        where: { accountId },
        data: {
          currentZone: zone,
          pendingZone: null,
          transitionStartedAt: null,
          version: { increment: 1 },
        },
      });
    }
    if (latest) start = latest.endsAt;
    else start = ordinaryDayAt(now, zone).startsAt;
    while (true) {
      const transition =
        pending !== null &&
        transitionStart !== null &&
        start.getTime() === transitionStart.getTime();
      const boundary = transition
        ? transitionDayFrom(start, pending!)
        : ordinaryDayAt(start, zone);
      if (transition && now >= boundary.endsAt) {
        zone = pending!;
        pending = null;
        transitionStart = null;
        await tx.learningCalendar.update({
          where: { accountId },
          data: {
            currentZone: zone,
            pendingZone: null,
            transitionStartedAt: null,
            version: { increment: 1 },
          },
        });
      }
      const current = now < boundary.endsAt;
      if (current || transition) {
        const inserted = await tx.learningDay.create({
          data: {
            accountId,
            ordinal,
            startsAt: boundary.startsAt,
            endsAt: boundary.endsAt,
            zoneName: boundary.zone,
            isTransition: boundary.transition,
            calendarLabel: boundary.calendarLabel,
          },
        });
        if (current) {
          const dueGoals = await tx.environmentGoal.findMany({
            where: {
              environment: { accountId, inaccessibleAt: null },
              pendingFromOrdinal: { lte: ordinal },
            },
          });
          for (const goal of dueGoals) {
            if (goal.pendingGoal === null)
              throw new ProgressError('GOAL_PENDING_INCONSISTENT');
            await tx.environmentGoal.update({
              where: { environmentId: goal.environmentId },
              data: {
                currentGoal: goal.pendingGoal,
                pendingGoal: null,
                pendingFromOrdinal: null,
                version: { increment: 1 },
              },
            });
          }
          return this.dayState(inserted);
        }
      }
      start = boundary.endsAt;
      ordinal += 1n;
      if (ordinal > 1000000n) throw new ProgressError('CALENDAR_RANGE_INVALID');
    }
  }

  private dayState(day: {
    id: string;
    ordinal: bigint;
    startsAt: Date;
    endsAt: Date;
    zoneName: string;
    isTransition: boolean;
  }): LearningDayState {
    return {
      id: day.id,
      ordinal: day.ordinal,
      startsAt: day.startsAt,
      endsAt: day.endsAt,
      zone: day.zoneName,
      transition: day.isTransition,
    };
  }
}
