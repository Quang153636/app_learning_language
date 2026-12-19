import { Injectable } from '@nestjs/common';
import type { Prisma } from '../../platform/persistence/generated/client';

export type DailyGoal = 5 | 10 | 20;

@Injectable()
export class GoalService {
  async initializeCalendar(
    _tx: Prisma.TransactionClient,
    _accountId: string,
    _zone: string,
  ): Promise<void> {
    await _tx.learningCalendar.upsert({
      where: { accountId: _accountId },
      create: { accountId: _accountId, currentZone: _zone },
      update: { currentZone: _zone, pendingZone: null, transitionStartedAt: null, version: { increment: 1 } },
    });
  }

  async setInitialGoal(
    _tx: Prisma.TransactionClient,
    _environmentId: string,
    _goal: DailyGoal,
  ): Promise<void> {
    await _tx.environmentGoal.create({
      data: { environmentId: _environmentId, currentGoal: _goal },
    });
  }
}
