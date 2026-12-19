import { Injectable } from '@nestjs/common';
import { createHmac, timingSafeEqual } from 'node:crypto';
import { PrismaService } from '../../platform/persistence/prisma.service';
import { EnvironmentService } from '../learning-environment/environment.service';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';
import { StudyError } from './study.error';

export interface PracticeHistoryPage {
  items: Array<{
    assessmentId: string;
    itemId: string | null;
    redacted: boolean;
    sessionId: string;
    sessionStatus: string;
    mode: string;
    learningDayId: string;
    originalOrder: string;
    acceptedAt: string;
    effectiveResult: string;
    rating: string | null;
    materialVersion: number;
  }>;
  nextCursor: string | null;
  hasMore: boolean;
}

@Injectable()
export class PracticeHistoryService {
  private readonly cursorKey = (() => {
    const key = process.env.AUTH_HMAC_KEY;
    if (!key || !/^[0-9a-f]{64}$/iu.test(key))
      throw new Error('HISTORY_CURSOR_CONFIGURATION_INVALID');
    return createHmac('sha256', Buffer.from(key, 'hex'))
      .update('LINGOLENS_HISTORY_CURSOR_V1')
      .digest();
  })();

  constructor(
    private readonly prisma: PrismaService,
    private readonly environments: EnvironmentService,
  ) {}

  async read(
    actor: AuthorizedAccountActor,
    environmentId: string,
    contextVersion: bigint,
    input: {
      cursor?: string;
      limit?: number;
      fromDayOrdinal?: bigint;
      toDayOrdinal?: bigint;
    },
  ): Promise<PracticeHistoryPage> {
    const limit = input.limit ?? 20;
    if (
      !Number.isInteger(limit) ||
      limit < 1 ||
      limit > 50 ||
      (input.fromDayOrdinal !== undefined && input.fromDayOrdinal < 1n) ||
      (input.toDayOrdinal !== undefined && input.toDayOrdinal < 1n) ||
      (input.fromDayOrdinal !== undefined &&
        input.toDayOrdinal !== undefined &&
        input.fromDayOrdinal > input.toDayOrdinal)
    )
      throw new StudyError('HISTORY_QUERY_INVALID');
    const scope = JSON.stringify({
      accountId: actor.accountId,
      environmentId,
      contextVersion: contextVersion.toString(),
      from: input.fromDayOrdinal?.toString() ?? null,
      to: input.toDayOrdinal?.toString() ?? null,
    });
    const cursor = input.cursor ? this.readCursor(input.cursor, scope) : null;
    return this.prisma.$transaction(async (tx) => {
      await this.environments.assertActiveContextInTransaction(
        tx,
        actor,
        environmentId,
        contextVersion,
      );
      const selection = await tx.activeEnvironment.findUniqueOrThrow({
        where: { accountId: actor.accountId },
      });
      const rows = await tx.studyAssessment.findMany({
        where: {
          accountId: actor.accountId,
          environmentId,
          ...(cursor
            ? {
                OR: [
                  { originalSequence: { lt: BigInt(cursor.sequence) } },
                  {
                    originalSequence: BigInt(cursor.sequence),
                    id: { lt: cursor.id },
                  },
                ],
              }
            : {}),
          learningDay: {
            ordinal: {
              ...(input.fromDayOrdinal ? { gte: input.fromDayOrdinal } : {}),
              ...(input.toDayOrdinal ? { lte: input.toDayOrdinal } : {}),
            },
          },
        },
        include: {
          question: {
            include: {
              session: { include: { originSession: true } },
            },
          },
        },
        orderBy: [{ originalSequence: 'desc' }, { id: 'desc' }],
        take: limit + 1,
      });
      const hasMore = rows.length > limit;
      const page = rows.slice(0, limit);
      const liveItems = await tx.vocabularyItem.findMany({ where: { accountId: actor.accountId, environmentId,
        id: { in: page.map((row) => row.question.vocabularyItemId) }, deletedAt: null }, select: { id: true } });
      const liveIds = new Set(liveItems.map((item) => item.id));
      return {
        items: page.map((row) => {
          const session = row.question.session;
          const invalidated =
            (session.status === 'ACTIVE' || session.status === 'PAUSED') &&
            (session.contextVersion !== selection.contextVersion ||
              !!session.originSession.revokedAt);
          const redacted = !liveIds.has(row.question.vocabularyItemId) || (row.question.front === '' && row.question.back === '');
          return {
            assessmentId: row.id,
            itemId: redacted ? null : row.question.vocabularyItemId,
            redacted,
            sessionId: session.id,
            sessionStatus: invalidated ? 'INVALID' : session.status,
            mode: session.mode,
            learningDayId: row.learningDayId,
            originalOrder: row.originalSequence.toString(),
            acceptedAt: row.originalAcceptedAt.toISOString(),
            effectiveResult: row.effectiveKind,
            rating: row.rating,
            materialVersion: row.question.itemMaterialVersion,
          };
        }),
        hasMore,
        nextCursor:
          hasMore && page.length
            ? this.writeCursor(
                scope,
                page[page.length - 1].originalSequence.toString(),
                page[page.length - 1].id,
              )
            : null,
      };
    });
  }

  private writeCursor(scope: string, sequence: string, id: string): string {
    const payload = Buffer.from(
      JSON.stringify({ scope, sequence, id }),
    ).toString('base64url');
    const mac = createHmac('sha256', this.cursorKey)
      .update(payload)
      .digest('base64url');
    return `${payload}.${mac}`;
  }

  private readCursor(
    value: string,
    scope: string,
  ): { sequence: string; id: string } {
    if (value.length > 2048) throw new StudyError('CURSOR_INVALID');
    const parts = value.split('.');
    if (parts.length !== 2 || !parts[0] || !parts[1])
      throw new StudyError('CURSOR_INVALID');
    const actual = Buffer.from(parts[1], 'base64url');
    const expected = createHmac('sha256', this.cursorKey)
      .update(parts[0])
      .digest();
    if (actual.length !== expected.length || !timingSafeEqual(actual, expected))
      throw new StudyError('CURSOR_INVALID');
    try {
      const decoded = JSON.parse(
        Buffer.from(parts[0], 'base64url').toString('utf8'),
      ) as { scope: string; sequence: string; id: string };
      if (
        decoded.scope !== scope ||
        !/^[1-9][0-9]*$/u.test(decoded.sequence) ||
        !/^[0-9a-f-]{36}$/iu.test(decoded.id)
      )
        throw new Error();
      return { sequence: decoded.sequence, id: decoded.id };
    } catch {
      throw new StudyError('CURSOR_INVALID');
    }
  }
}
