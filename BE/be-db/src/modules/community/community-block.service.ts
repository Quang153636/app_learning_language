import { Injectable } from '@nestjs/common';
import type { Prisma } from '../../platform/persistence/generated/client';
import { PrismaService } from '../../platform/persistence/prisma.service';
import { AccountAccessService } from '../identity-access/account-access.service';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';
import { CommunityError } from './community.error';

export interface BlockState { accountId: string; active: boolean; version: number }
const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/iu;

@Injectable()
export class CommunityBlockService {
  constructor(private readonly prisma: PrismaService, private readonly accountAccess: AccountAccessService) {}

  async removeAccountInTransaction(tx: Prisma.TransactionClient, accountId: string): Promise<void> {
    await tx.accountBlock.deleteMany({ where: { OR: [
      { blockerAccountId: accountId }, { blockedAccountId: accountId },
    ] } });
  }

  async set(actor: AuthorizedAccountActor, targetAccountId: string, expectedVersion: number, active: boolean): Promise<BlockState> {
    if (!uuid.test(targetAccountId)) throw new CommunityError('TARGET_UNAVAILABLE');
    targetAccountId = targetAccountId.toLowerCase();
    if (actor.accountId === targetAccountId) throw new CommunityError('SELF_BLOCK');
    return this.prisma.$transaction(async (tx) => {
      await this.accountAccess.requireActive(tx, actor);
      if (!await this.accountAccess.isAddressableAccountInTransaction(tx, targetAccountId)) throw new CommunityError('TARGET_UNAVAILABLE');
      const key = { blockerAccountId_blockedAccountId: { blockerAccountId: actor.accountId, blockedAccountId: targetAccountId } };
      const existing = await tx.accountBlock.findUnique({ where: key });
      if (!existing) {
        if (expectedVersion !== 0) throw new CommunityError('VERSION_CONFLICT');
        if (!active) return { accountId: targetAccountId, active: false, version: 0 };
        const created = await tx.accountBlock.create({ data: { blockerAccountId: actor.accountId, blockedAccountId: targetAccountId } });
        return { accountId: targetAccountId, active: true, version: created.version };
      }
      if (existing.version !== expectedVersion) throw new CommunityError('VERSION_CONFLICT');
      const wasActive = existing.removedAt === null;
      if (wasActive === active) return { accountId: targetAccountId, active, version: existing.version };
      const changed = await tx.accountBlock.update({ where: key, data: { removedAt: active ? null : new Date(), version: { increment: 1 } } });
      return { accountId: targetAccountId, active, version: changed.version };
    });
  }

  async exact(actor: AuthorizedAccountActor, targetAccountId: string): Promise<BlockState> {
    targetAccountId = targetAccountId.toLowerCase();
    if (!uuid.test(targetAccountId) || actor.accountId === targetAccountId) throw new CommunityError('TARGET_UNAVAILABLE');
    return this.prisma.$transaction(async (tx) => {
      await this.accountAccess.requireActive(tx, actor);
      const row = await tx.accountBlock.findUnique({ where: { blockerAccountId_blockedAccountId: { blockerAccountId: actor.accountId, blockedAccountId: targetAccountId } } });
      return { accountId: targetAccountId, active: !!row && row.removedAt === null, version: row?.version ?? 0 };
    });
  }

  async listActive(actor: AuthorizedAccountActor): Promise<BlockState[]> {
    return (await this.listPage(actor)).items;
  }

  async listPage(actor: AuthorizedAccountActor, after?: string): Promise<{ items: BlockState[]; nextCursor: string | null }> {
    if (after && !uuid.test(after)) throw new CommunityError('CURSOR_INVALID');
    return this.prisma.$transaction(async (tx) => {
      await this.accountAccess.requireActive(tx, actor);
      const rows = await tx.accountBlock.findMany({ where: { blockerAccountId: actor.accountId, removedAt: null,
        ...(after ? { blockedAccountId: { gt: after } } : {}) }, orderBy: { blockedAccountId: 'asc' }, take: 21 });
      const page = rows.slice(0, 20);
      return { items: page.map((row) => ({ accountId: row.blockedAccountId, active: true, version: row.version })),
        nextCursor: rows.length > 20 ? page.at(-1)!.blockedAccountId : null };
    });
  }

  async isBlockedPair(firstAccountId: string, secondAccountId: string): Promise<boolean> {
    if (firstAccountId === secondAccountId) return false;
    return this.prisma.$transaction((tx) => this.isBlockedPairInTransaction(tx, firstAccountId, secondAccountId));
  }

  async isBlockedPairInTransaction(tx: Prisma.TransactionClient, firstAccountId: string, secondAccountId: string): Promise<boolean> {
    if (firstAccountId === secondAccountId) return false;
    const row = await tx.accountBlock.findFirst({ where: { removedAt: null, OR: [
      { blockerAccountId: firstAccountId, blockedAccountId: secondAccountId },
      { blockerAccountId: secondAccountId, blockedAccountId: firstAccountId },
    ] }, select: { blockerAccountId: true } });
    return !!row;
  }
}
