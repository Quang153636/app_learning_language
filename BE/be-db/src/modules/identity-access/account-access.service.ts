import { Injectable } from '@nestjs/common';
import type { Prisma } from '../../platform/persistence/generated/client';
import type { AuthorizedAccountActor } from './actor-context';
import { AccountAccessError } from './account-access.error';

@Injectable()
export class AccountAccessService {
  async hasValidSessionInTransaction(tx: Prisma.TransactionClient, accountId: string, now: Date): Promise<boolean> {
    const sessions = await tx.authSession.findMany({ where: { accountId, revokedAt: null, issuedAt: { lte: now }, absoluteExpiresAt: { gt: now } },
      select: { lastUserActivityAt: true, idleSeconds: true } });
    return sessions.some((session) => now.getTime() < session.lastUserActivityAt.getTime() + session.idleSeconds * 1000);
  }
  async requireActiveAccountInTransaction(tx: Prisma.TransactionClient, accountId: string): Promise<void> {
    if (!/^[0-9a-f]{8}-[0-9a-f-]{27,}$/i.test(accountId)) throw new AccountAccessError('ACCOUNT_UNAVAILABLE');
    const locked = await tx.$queryRaw<{ id: string }[]>`
      SELECT id FROM account WHERE id = ${accountId}::uuid FOR UPDATE
    `;
    if (locked.length !== 1 || !await this.isActiveAccountInTransaction(tx, accountId))
      throw new AccountAccessError('ACCOUNT_UNAVAILABLE');
  }
  async isAddressableAccountInTransaction(tx: Prisma.TransactionClient, accountId: string): Promise<boolean> {
    const account = await tx.account.findUnique({ where: { id: accountId }, select: { inaccessibleAt: true } });
    return !!account && !account.inaccessibleAt;
  }

  async isActiveAccountInTransaction(tx: Prisma.TransactionClient, accountId: string): Promise<boolean> {
    const account = await tx.account.findUnique({ where: { id: accountId }, select: { status: true, inaccessibleAt: true } });
    return account?.status === 'ACTIVE' && !account.inaccessibleAt;
  }
  async requireActive(
    tx: Prisma.TransactionClient,
    actor: AuthorizedAccountActor,
  ): Promise<void> {
    // Serialize account-level decisions before checking the original session.
    await this.requireActiveAccountInTransaction(tx, actor.accountId);
    // HTTP actors carry the original Backend session; fixture-only actors do not.
    if (actor.sessionId) {
      const rows = await tx.$queryRaw<{ id: string }[]>`
        SELECT id FROM auth_session WHERE id = ${actor.sessionId}::uuid AND account_id = ${actor.accountId}::uuid FOR UPDATE
      `;
      if (rows.length !== 1) throw new AccountAccessError('SESSION_INVALID');
      const session = await tx.authSession.findUnique({
        where: { id: actor.sessionId },
      });
      const now = Date.now();
      if (
        !session ||
        session.revokedAt ||
        now >= session.absoluteExpiresAt.getTime() ||
        now >= session.lastUserActivityAt.getTime() + session.idleSeconds * 1000
      )
        throw new AccountAccessError('SESSION_INVALID');
    }
  }
}
