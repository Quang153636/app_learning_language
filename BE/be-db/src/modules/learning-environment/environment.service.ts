import { Injectable } from '@nestjs/common';
import type { Prisma } from '../../platform/persistence/generated/client';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';
import { PrismaService } from '../../platform/persistence/prisma.service';
import { AccountAccessService } from '../identity-access/account-access.service';
import { EnvironmentError } from './environment.error';

export type LearningLanguage = 'EN' | 'ZH' | 'JA' | 'KO';
export interface EnvironmentSummary {
  id: string;
  version: number;
  language: LearningLanguage;
  currentGoal: number;
  pendingGoal: number | null;
  pendingFromOrdinal: string | null;
  goalVersion: number;
  active: boolean;
}
export interface ActiveSelection {
  environmentId: string;
  contextVersion: bigint;
}

@Injectable()
export class EnvironmentService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly access: AccountAccessService,
  ) {}

  async removeAccountEnvironmentsInTransaction(tx: Prisma.TransactionClient, accountId: string): Promise<void> {
    await tx.activeEnvironment.deleteMany({ where: { accountId } });
    await tx.learningEnvironment.deleteMany({ where: { accountId } });
  }

  async activeOwnedEnvironmentInTransaction(tx: Prisma.TransactionClient, accountId: string): Promise<ActiveSelection | null> {
    const selected = await tx.activeEnvironment.findUnique({ where: { accountId } });
    if (!selected?.environmentId) return null;
    const origin = await tx.learningEnvironment.findFirst({ where: { id: selected.environmentId, accountId, inaccessibleAt: null }, select: { id: true } });
    return origin ? { environmentId: origin.id, contextVersion: selected.contextVersion } : null;
  }

  async liveOriginLanguageInTransaction(tx: Prisma.TransactionClient, accountId: string, environmentId: string): Promise<LearningLanguage | null> {
    const origin = await tx.learningEnvironment.findFirst({ where: { id: environmentId, accountId, inaccessibleAt: null }, select: { languageCode: true } });
    return origin ? origin.languageCode as LearningLanguage : null;
  }

  async createWithinTransaction(
    _tx: Prisma.TransactionClient,
    _accountId: string,
    _language: LearningLanguage,
  ): Promise<string> {
    const created = await _tx.learningEnvironment.create({
      data: {
        accountId: _accountId,
        languageCode: _language,
      },
    });
    return created.id;
  }

  async listOwned(
    _actor: AuthorizedAccountActor,
  ): Promise<EnvironmentSummary[]> {
    return this.prisma.$transaction((tx) =>
      this.listOwnedInTransaction(tx, _actor),
    );
  }

  async listOwnedInTransaction(
    tx: Prisma.TransactionClient,
    _actor: AuthorizedAccountActor,
  ): Promise<EnvironmentSummary[]> {
    await this.access.requireActive(tx, _actor);
    const [items, selection] = await Promise.all([
      tx.learningEnvironment.findMany({
        where: { accountId: _actor.accountId, inaccessibleAt: null },
        include: { goal: true },
        orderBy: [{ languageCode: 'asc' }, { id: 'asc' }],
      }),
      tx.activeEnvironment.findUnique({
        where: { accountId: _actor.accountId },
      }),
    ]);
    return items.map((item) => {
      if (!item.goal) throw new EnvironmentError('GOAL_MISSING');
      return {
        id: item.id,
        version: item.version,
        language: item.languageCode as LearningLanguage,
        currentGoal: item.goal.currentGoal,
        pendingGoal: item.goal.pendingGoal,
        pendingFromOrdinal: item.goal.pendingFromOrdinal?.toString() ?? null,
        goalVersion: item.goal.version,
        active: selection?.environmentId === item.id,
      };
    });
  }

  async switchActive(
    _actor: AuthorizedAccountActor,
    _environmentId: string,
    _expectedContextVersion: bigint,
  ): Promise<ActiveSelection> {
    return this.prisma.$transaction(async (tx) => {
      await this.access.requireActive(tx, _actor);
      const target = await tx.learningEnvironment.findFirst({
        where: {
          id: _environmentId,
          accountId: _actor.accountId,
          inaccessibleAt: null,
        },
      });
      if (!target) throw new EnvironmentError('ENVIRONMENT_UNAVAILABLE');
      const selected = await tx.activeEnvironment.findUnique({
        where: { accountId: _actor.accountId },
      });
      if (!selected || selected.contextVersion !== _expectedContextVersion) {
        throw new EnvironmentError('CONTEXT_CONFLICT');
      }
      if (selected.environmentId === target.id) {
        return {
          environmentId: target.id,
          contextVersion: selected.contextVersion,
        };
      }
      const changed = await tx.activeEnvironment.updateMany({
        where: {
          accountId: _actor.accountId,
          contextVersion: _expectedContextVersion,
        },
        data: {
          environmentId: target.id,
          contextVersion: { increment: 1 },
          selectedAt: new Date(),
        },
      });
      if (changed.count !== 1) throw new EnvironmentError('CONTEXT_CONFLICT');
      return {
        environmentId: target.id,
        contextVersion: _expectedContextVersion + 1n,
      };
    });
  }

  async assertActiveContext(
    _actor: AuthorizedAccountActor,
    _environmentId: string,
    _contextVersion: bigint,
  ): Promise<void> {
    await this.prisma.$transaction(async (tx) => {
      await this.assertActiveContextInTransaction(
        tx,
        _actor,
        _environmentId,
        _contextVersion,
      );
    });
  }

  async assertActiveContextInTransaction(
    tx: Prisma.TransactionClient,
    actor: AuthorizedAccountActor,
    environmentId: string,
    contextVersion: bigint,
  ): Promise<void> {
    await this.access.requireActive(tx, actor);
    const [selected, target] = await Promise.all([
      tx.activeEnvironment.findUnique({
        where: { accountId: actor.accountId },
      }),
      tx.learningEnvironment.findFirst({
        where: {
          id: environmentId,
          accountId: actor.accountId,
          inaccessibleAt: null,
        },
      }),
    ]);
    if (
      !target ||
      selected?.environmentId !== environmentId ||
      selected.contextVersion !== contextVersion
    ) {
      throw new EnvironmentError('CONTEXT_CONFLICT');
    }
  }
}
