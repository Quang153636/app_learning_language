import { Injectable } from '@nestjs/common';
import type { Prisma } from '../../platform/persistence/generated/client';
import { PrismaService } from '../../platform/persistence/prisma.service';
import { EnvironmentService } from '../learning-environment/environment.service';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';
import { foldText17 } from '../../platform/text/unicode17';

@Injectable()
export class VocabularyReadService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly environments: EnvironmentService,
  ) {}

  async listLiveInTransaction(
    tx: Prisma.TransactionClient,
    environmentId: string,
    take: number,
  ): Promise<VocabularyLibrarySnapshot[]> {
    return tx.vocabularyItem.findMany({
      where: { environmentId, deletedAt: null },
      select: safeVocabularySelect,
      orderBy: [{ savedAt: 'desc' }, { id: 'desc' }],
      take,
    });
  }

  async assertLiveIdsInTransaction(
    tx: Prisma.TransactionClient,
    environmentId: string,
    ids: string[],
  ): Promise<void> {
    const found = await tx.vocabularyItem.count({
      where: { environmentId, id: { in: ids }, deletedAt: null },
    });
    if (found !== ids.length) throw new Error('VOCABULARY_UNAVAILABLE');
  }

  async getOwned(
    actor: AuthorizedAccountActor,
    environmentId: string,
    contextVersion: bigint,
    id: string,
  ): Promise<VocabularyLibrarySnapshot> {
    return this.prisma.$transaction(async (tx) => {
      await this.environments.assertActiveContextInTransaction(
        tx,
        actor,
        environmentId,
        contextVersion,
      );
      const item = await tx.vocabularyItem.findFirst({
        where: {
          id,
          accountId: actor.accountId,
          environmentId,
          deletedAt: null,
        },
        select: safeVocabularySelect,
      });
      if (!item) throw new Error('VOCABULARY_UNAVAILABLE');
      return item;
    });
  }

  async findDuplicateCandidates(
    actor: AuthorizedAccountActor,
    environmentId: string,
    contextVersion: bigint,
    term: string,
  ): Promise<VocabularyLibrarySnapshot[]> {
    const trimmed = term.replace(/^\p{White_Space}+|\p{White_Space}+$/gu, '');
    if (!trimmed) throw new Error('TERM_REQUIRED');
    const key = foldText17(trimmed);
    return this.prisma.$transaction(async (tx) => {
      await this.environments.assertActiveContextInTransaction(
        tx,
        actor,
        environmentId,
        contextVersion,
      );
      return tx.vocabularyItem.findMany({
        where: {
          accountId: actor.accountId,
          environmentId,
          deletedAt: null,
          termKey: key,
        },
        select: safeVocabularySelect,
        orderBy: [{ savedAt: 'asc' }, { id: 'asc' }],
      });
    });
  }
}

const safeVocabularySelect = {
  id: true,
  environmentId: true,
  term: true,
  readingText: true,
  readingKind: true,
  meaningVi: true,
  exampleTarget: true,
  exampleVi: true,
  savedAt: true,
  contentVersion: true,
  materialVersion: true,
} as const;

export interface VocabularyLibrarySnapshot {
  id: string;
  environmentId: string;
  term: string | null;
  readingText: string | null;
  readingKind: string | null;
  meaningVi: string | null;
  exampleTarget: string | null;
  exampleVi: string | null;
  savedAt: Date;
  contentVersion: number;
  materialVersion: number;
}
