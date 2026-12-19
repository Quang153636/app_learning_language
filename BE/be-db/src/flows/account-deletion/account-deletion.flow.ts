import { createHash } from 'node:crypto';
import { Inject, Injectable } from '@nestjs/common';
import type { Prisma } from '../../platform/persistence/generated/client';
import { PrismaService } from '../../platform/persistence/prisma.service';
import { AccountAccessService } from '../../modules/identity-access/account-access.service';
import { AuthService } from '../../modules/identity-access/auth.service';
import { NotificationService } from '../../modules/notifications/notification.service';
import { DeviceBindingService } from '../../modules/notifications/device-binding.service';
import type { AuthorizedAccountActor } from '../../modules/identity-access/actor-context';

const DAY = 86_400_000;
export const ACCOUNT_DELETION_CLOCK = Symbol('ACCOUNT_DELETION_CLOCK');
export type AccountDeletionState = { deletionId: string; status: string; acceptedAt: string; activeDataDueAt: string };

// I21 remains an internal operation until the B3/B8 scoped I23a status proof is approved.
@Injectable()
export class AccountDeletionFlow {
  constructor(private readonly db: PrismaService, private readonly access: AccountAccessService,
    private readonly auth: AuthService, private readonly notifications: NotificationService,
    private readonly bindings: DeviceBindingService,
    @Inject(ACCOUNT_DELETION_CLOCK) private readonly now: () => Date) {}

  async accept(actor: AuthorizedAccountActor, input: { expectedVersion: number; reauthenticationGrant: string;
    confirmation: string; requestKey: string }): Promise<AccountDeletionState> {
    if (!actor.sessionId || !Number.isSafeInteger(input.expectedVersion) || input.expectedVersion < 1 ||
      input.confirmation !== 'DELETE_MY_ACCOUNT' || !input.requestKey || input.requestKey.length > 200 ||
      Array.from(input.requestKey).some((char) => char.codePointAt(0)! < 32 || char.codePointAt(0)! === 127))
      throw new Error('ACCOUNT_DELETION_INVALID');
    const now = this.now();
    if (!Number.isFinite(now.getTime())) throw new Error('ACCOUNT_DELETION_INVALID');
    const digest = createHash('sha256').update(JSON.stringify({ expectedVersion: input.expectedVersion,
      confirmation: input.confirmation })).digest('hex');
    return this.db.$transaction(async (tx: Prisma.TransactionClient) => {
      await this.access.requireActive(tx, actor);
      const existing = await tx.accountDeletionRequest.findUnique({ where: { accountId: actor.accountId } });
      if (existing) throw new Error('ACCOUNT_DELETING');
      await this.auth.acceptAccountDeletionInTransaction(tx, { accountId: actor.accountId, sessionId: actor.sessionId! },
        input.expectedVersion, input.reauthenticationGrant, now);
      await this.notifications.invalidateAccountInTransaction(tx, actor.accountId, now);
      await this.bindings.invalidateAccountInTransaction(tx, actor.accountId, now);
      const due = new Date(now.getTime() + 7 * DAY);
      const receipt = await tx.accountDeletionRequest.create({ data: { accountId: actor.accountId, acceptedAt: now,
        activeDataDueAt: due, status: 'PENDING_ACTIVE_CLEANUP', expiresAt: new Date(due.getTime() + 30 * DAY) } });
      const requestKeyDigest = createHash('sha256').update(input.requestKey).digest('hex');
      await tx.operationReceipt.create({ data: { scopeKind: 'ACCOUNT', scopeId: actor.accountId,
        operationKind: 'DELETE_ACCOUNT', requestKey: requestKeyDigest, requestDigest: digest,
        outcomeRef: receipt.id, status: 'ACCEPTED', expiresAt: receipt.expiresAt } });
      await tx.durableJob.create({ data: { jobKind: 'ACCOUNT_DELETE_ACTIVE', sourceKind: 'ACCOUNT_DELETION',
        sourceRef: receipt.id, dedupeKey: `ACCOUNT_DELETE_ACTIVE:${receipt.id}`, dueAt: now, expiresAt: due,
        status: 'PENDING', payloadMinimal: {} } });
      return { deletionId: receipt.id, status: receipt.status, acceptedAt: now.toISOString(), activeDataDueAt: due.toISOString() };
    }, { maxWait: 15_000, timeout: 30_000 });
  }
}
