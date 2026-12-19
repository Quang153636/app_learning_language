import { Injectable } from '@nestjs/common';
import type { Prisma } from '../../platform/persistence/generated/client';
import { LibraryError } from './library.error';

// Library owns membership writes; the Vocabulary flow supplies its transaction.
@Injectable()
export class LibrarySaveService {
  async removeItemReferencesInTransaction(tx: Prisma.TransactionClient, environmentId: string, itemId: string): Promise<void> {
    const rows = await tx.collectionMembership.findMany({ where: { environmentId, vocabularyItemId: itemId }, select: { collectionId: true } });
    await tx.collectionMembership.deleteMany({ where: { environmentId, vocabularyItemId: itemId } });
    for (const row of rows) await tx.collection.updateMany({ where: { id: row.collectionId, deletedAt: null }, data: { version: { increment: 1 } } });
  }
  async attachAtVocabularySave(
    tx: Prisma.TransactionClient,
    accountId: string,
    environmentId: string,
    itemId: string,
    collectionIds: readonly string[],
  ): Promise<void> {
    const groups = await tx.collection.findMany({ where: { id: { in: [...collectionIds] }, accountId, environmentId, deletedAt: null } });
    if (groups.length !== collectionIds.length) throw new LibraryError('COLLECTION_UNAVAILABLE');
    for (const group of groups) {
      const membership = await tx.collectionMembership.createMany({ data: [{ collectionId: group.id, vocabularyItemId: itemId, environmentId }], skipDuplicates: true });
      if (membership.count) {
        const changed = await tx.collection.updateMany({ where: { id: group.id, version: group.version, deletedAt: null }, data: { version: { increment: 1 } } });
        if (changed.count !== 1) throw new LibraryError('VERSION_CONFLICT');
      }
    }
  }
}
