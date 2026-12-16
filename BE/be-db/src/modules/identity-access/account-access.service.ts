import { Injectable } from '@nestjs/common';
import type { Prisma } from '../../platform/persistence/generated/client';
import type { AuthorizedAccountActor } from './actor-context';
import { AccountAccessError } from './account-access.error';

@Injectable()
export class AccountAccessService {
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
  }
}
