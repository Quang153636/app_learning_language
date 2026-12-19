import type { Prisma } from '../../platform/persistence/generated/client';

// Profile-owned enrollment seam used by Identity's registration transaction.
export async function createRegistrationProfileInTransaction(tx: Prisma.TransactionClient, accountId: string, displayName: string): Promise<void> {
  await tx.profile.create({ data: { accountId, displayName, ageEligibility: 'UNKNOWN' } });
}
