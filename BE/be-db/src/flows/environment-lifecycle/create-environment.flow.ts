import { Injectable } from '@nestjs/common';
import { createHash } from 'node:crypto';
import { PrismaService } from '../../platform/persistence/prisma.service';
import type { AuthorizedAccountActor } from '../../modules/identity-access/actor-context';
import { AccountAccessService } from '../../modules/identity-access/account-access.service';
import {
  EnvironmentService,
  type EnvironmentSummary,
  type LearningLanguage,
} from '../../modules/learning-environment/environment.service';
import {
  GoalService,
  type DailyGoal,
} from '../../modules/progress/goal.service';
import { EnvironmentError } from '../../modules/learning-environment/environment.error';

export interface CreateEnvironmentInput {
  language: LearningLanguage;
  goal: DailyGoal;
  confirmedLearningZone?: string;
  requestKey: string;
}

@Injectable()
export class CreateEnvironmentFlow {
  constructor(
    private readonly prisma: PrismaService,
    private readonly access: AccountAccessService,
    private readonly environments: EnvironmentService,
    private readonly goals: GoalService,
  ) {}

  async create(
    actor: AuthorizedAccountActor,
    input: CreateEnvironmentInput,
  ): Promise<EnvironmentSummary> {
    if (!['EN', 'ZH', 'JA', 'KO'].includes(input.language))
      throw new EnvironmentError('LANGUAGE_UNSUPPORTED');
    if (![5, 10, 20].includes(input.goal))
      throw new EnvironmentError('GOAL_INVALID');
    if (typeof input.requestKey !== 'string') {
      throw new EnvironmentError('IDEMPOTENCY_KEY_INVALID');
    }
    let hasControlCharacter = false;
    for (let index = 0; index < input.requestKey.length; index += 1) {
      const code = input.requestKey.charCodeAt(index);
      if (code < 32 || code === 127) hasControlCharacter = true;
    }
    if (
      !input.requestKey ||
      input.requestKey.length > 200 ||
      hasControlCharacter
    ) {
      throw new EnvironmentError('IDEMPOTENCY_KEY_INVALID');
    }
    const zone = input.confirmedLearningZone;
    if (zone !== undefined) {
      try {
        if (zone.trim() !== zone) throw new Error('invalid zone');
        new Intl.DateTimeFormat('en', { timeZone: zone });
      } catch {
        throw new EnvironmentError('ZONE_INVALID');
      }
    }
    const digest = createHash('sha256')
      .update(
        JSON.stringify({
          language: input.language,
          goal: input.goal,
          zone: zone ?? null,
        }),
      )
      .digest('hex');

    return this.prisma.$transaction(async (tx) => {
      await this.access.requireActive(tx, actor);
      const key = {
        scopeKind: 'ACCOUNT',
        scopeId: actor.accountId,
        operationKind: 'CREATE_ENVIRONMENT',
        requestKey: input.requestKey,
      };
      const receipt = await tx.operationReceipt.findUnique({
        where: { scopeKind_scopeId_operationKind_requestKey: key },
      });
      if (receipt) {
        if (receipt.requestDigest !== digest)
          throw new EnvironmentError('IDEMPOTENCY_KEY_REUSE');
        if (receipt.expiresAt <= new Date() || !receipt.outcomeRef)
          throw new EnvironmentError('RECEIPT_EXPIRED');
        const original = await tx.learningEnvironment.findFirst({
          where: {
            id: receipt.outcomeRef,
            accountId: actor.accountId,
            inaccessibleAt: null,
          },
          include: { goal: true },
        });
        if (!original?.goal)
          throw new EnvironmentError('ENVIRONMENT_UNAVAILABLE');
        const selection = await tx.activeEnvironment.findUnique({
          where: { accountId: actor.accountId },
        });
        return {
          id: original.id,
          version: original.version,
          language: original.languageCode as LearningLanguage,
          currentGoal: original.goal.currentGoal,
          pendingGoal: original.goal.pendingGoal,
          pendingFromOrdinal:
            original.goal.pendingFromOrdinal?.toString() ?? null,
          goalVersion: original.goal.version,
          active: selection?.environmentId === original.id,
        };
      }
      const existing = await tx.learningEnvironment.findMany({
        where: { accountId: actor.accountId, inaccessibleAt: null },
      });
      if (existing.some((item) => item.languageCode === input.language))
        throw new EnvironmentError('ENVIRONMENT_EXISTS');
      const first = existing.length === 0;
      if (first && !zone)
        throw new EnvironmentError('ZONE_CONFIRMATION_REQUIRED');
      if (!first && zone !== undefined)
        throw new EnvironmentError('ZONE_ALREADY_CONFIRMED');
      const id = await this.environments.createWithinTransaction(
        tx,
        actor.accountId,
        input.language,
      );
      if (first)
        await this.goals.initializeCalendar(tx, actor.accountId, zone!);
      await this.goals.setInitialGoal(tx, id, input.goal);
      if (first) {
        const now = new Date();
        await tx.activeEnvironment.upsert({
          where: { accountId: actor.accountId },
          create: {
            accountId: actor.accountId,
            environmentId: id,
            contextVersion: 1n,
            selectedAt: now,
          },
          update: {
            environmentId: id,
            contextVersion: { increment: 1 },
            selectedAt: now,
          },
        });
      }
      await tx.operationReceipt.create({
        data: {
          ...key,
          requestDigest: digest,
          outcomeRef: id,
          status: 'ACCEPTED',
          // Local-only C1 receipt window; B8-D04 must approve retention before public exposure.
          expiresAt: new Date(Date.now() + 86_400_000),
        },
      });
      return {
        id,
        version: 1,
        language: input.language,
        currentGoal: input.goal,
        pendingGoal: null,
        pendingFromOrdinal: null,
        goalVersion: 1,
        active: first,
      };
    });
  }
}
