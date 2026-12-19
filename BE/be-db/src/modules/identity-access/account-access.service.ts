import { Injectable } from '@nestjs/common';
import type { Prisma } from '../../platform/persistence/generated/client';
import type { AuthorizedAccountActor } from './actor-context';
import { AccountAccessError } from './account-access.error';

@Injectable()
export class AccountAccessService {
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
    if (!/^[0-9a-f]{8}-[0-9a-f-]{27,}$/i.test(actor.accountId)) {
      throw new AccountAccessError('ACCOUNT_UNAVAILABLE');
    }
    // Serialize C1 account-level create/switch decisions and future status changes.
    const locked = await tx.$queryRaw<{ id: string }[]>`
      SELECT id FROM account WHERE id = ${actor.accountId}::uuid FOR UPDATE
    `;
    if (locked.length !== 1)
      throw new AccountAccessError('ACCOUNT_UNAVAILABLE');
    const account = await tx.account.findUnique({
      where: { id: actor.accountId },
    });
    if (account?.status !== 'ACTIVE' || account.inaccessibleAt) {
      throw new AccountAccessError('ACCOUNT_UNAVAILABLE');
    }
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
