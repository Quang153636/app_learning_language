import { createHash } from 'node:crypto';
import { Inject, Injectable } from '@nestjs/common';
import { PrismaService } from '../../platform/persistence/prisma.service';
import type { AuthorizedAccountActor } from '../../modules/identity-access/actor-context';
import { AccountAccessService } from '../../modules/identity-access/account-access.service';
import { AuthService } from '../../modules/identity-access/auth.service';
import { EnvironmentError } from '../../modules/learning-environment/environment.error';
import { CameraService } from '../../modules/camera/camera.service';
import { VocabularyItemService } from '../../modules/vocabulary/vocabulary-item.service';
import { LibraryService } from '../../modules/library/library.service';
import { StudyService } from '../../modules/study/study.service';
import { PracticeProgressService } from '../../modules/progress/practice-progress.service';
import { CommunityContentService } from '../../modules/community/community-content.service';
import { ModerationService } from '../../modules/moderation/moderation.service';
import { NotificationService } from '../../modules/notifications/notification.service';
import type { Prisma } from '../../platform/persistence/generated/client';

const DAY = 86_400_000;
export const ENVIRONMENT_DELETE_CLOCK = Symbol('ENVIRONMENT_DELETE_CLOCK');
export interface DeleteEnvironmentInput {
  environmentId: string;
  expectedVersion: number;
  contextVersion: bigint;
  replacementEnvironmentId: string | null;
  reauthenticationGrant: string;
  requestKey: string;
}
export interface EnvironmentDeletionState {
  deletionId: string;
  environmentId: string;
  activeEnvironmentId: string | null;
  contextVersion: string;
  status: 'PENDING_ACTIVE_CLEANUP' | 'COMPLETE_ACTIVE';
  acceptedAt: string;
  cleanupDueAt: string;
  completedAt: string | null;
}

function validRequestKey(value: string): boolean {
  return typeof value === 'string' && value.length > 0 && value.length <= 200 &&
    !Array.from(value).some((character) => { const code = character.codePointAt(0)!; return code < 32 || code === 127; });
}

@Injectable()
export class DeleteEnvironmentFlow {
  constructor(
    private readonly db: PrismaService,
    private readonly accounts: AccountAccessService,
    private readonly auth: AuthService,
    private readonly camera: CameraService,
    private readonly vocabulary: VocabularyItemService,
    private readonly library: LibraryService,
    private readonly study: StudyService,
    private readonly progress: PracticeProgressService,
    private readonly community: CommunityContentService,
    private readonly moderation: ModerationService,
    private readonly notifications: NotificationService,
    @Inject(ENVIRONMENT_DELETE_CLOCK) private readonly now: () => Date,
  ) {}

  // Reused by Account deletion after access has already been cut off. Module-owned
  // operations keep their deletion order and remove all live environment content.
  async removeOwnedEnvironmentInTransaction(tx: Prisma.TransactionClient, accountId: string,
    environmentId: string, now: Date, requireNoOtherAuthorDependents = false): Promise<{ mediaKeys: string[]; audioKeys: string[] }> {
    await this.study.lockSourceInTransaction(tx, environmentId);
    const targets = await this.community.planEnvironmentRemovalInTransaction(tx, accountId, environmentId);
    if (requireNoOtherAuthorDependents && targets.commentIds.length) {
      const otherAuthors = await tx.communityComment.count({ where: { id: { in: targets.commentIds },
        authorAccountId: { not: accountId } } });
      if (otherAuthors) throw new Error('ACCOUNT_DELETION_CROSS_ACCOUNT_DEPENDENCY');
    }
    await this.community.lockRemovalTargetsInTransaction(tx, targets);
    const inboxIds = await this.notifications.removeEnvironmentInTransaction(tx, accountId, environmentId,
      [...targets.postIds, ...targets.commentIds]);
    await this.moderation.detachDeletedEnvironmentTargetsInTransaction(tx, accountId, environmentId, targets, now);
    await this.community.removeEnvironmentInTransaction(tx, accountId, environmentId, targets);
    const mediaKeys = await this.camera.removeEnvironmentInTransaction(tx, accountId, environmentId);
    const progressDayIds = await this.progress.removeEnvironmentInTransaction(tx, environmentId);
    const studyDayIds = await this.study.removeEnvironmentInTransaction(tx, environmentId);
    await this.library.removeEnvironmentInTransaction(tx, environmentId);
    const audioKeys = await this.vocabulary.removeEnvironmentInTransaction(tx, environmentId);
    await this.progress.removeOrphanLearningDaysInTransaction(tx, accountId, [...progressDayIds, ...studyDayIds]);
    await tx.operationReceipt.deleteMany({ where: { scopeId: accountId, outcomeRef: { in: [
      environmentId, ...targets.postIds, ...targets.commentIds, ...inboxIds,
    ] } } });
    return { mediaKeys, audioKeys };
  }

  async delete(actor: AuthorizedAccountActor, input: DeleteEnvironmentInput): Promise<EnvironmentDeletionState> {
    if (!validRequestKey(input.requestKey)) throw new EnvironmentError('IDEMPOTENCY_KEY_INVALID');
    if (!Number.isInteger(input.expectedVersion) || input.expectedVersion < 1 ||
      input.contextVersion < 1n || !actor.sessionId) throw new EnvironmentError('DELETION_PRECONDITION_INVALID');
    const digest = createHash('sha256').update(JSON.stringify({ environmentId: input.environmentId,
      expectedVersion: input.expectedVersion, contextVersion: input.contextVersion.toString(),
      replacementEnvironmentId: input.replacementEnvironmentId })).digest('hex');
    return this.db.$transaction(async (tx) => {
      await this.accounts.requireActive(tx, actor);
      const receiptKey = { scopeKind: 'ACCOUNT', scopeId: actor.accountId, operationKind: 'DELETE_ENVIRONMENT', requestKey: input.requestKey };
      const existing = await tx.operationReceipt.findUnique({ where: { scopeKind_scopeId_operationKind_requestKey: receiptKey } });
      if (existing) {
        if (existing.requestDigest !== digest) throw new EnvironmentError('IDEMPOTENCY_KEY_REUSE');
        if (existing.expiresAt <= this.now() || !existing.outcomeRef) throw new EnvironmentError('RECEIPT_EXPIRED');
        const outcome = await tx.environmentDeletionReceipt.findFirst({ where: { id: existing.outcomeRef, accountId: actor.accountId } });
        if (!outcome) throw new EnvironmentError('RECEIPT_EXPIRED');
        return this.state(outcome);
      }
      const target = await tx.learningEnvironment.findFirst({ where: { id: input.environmentId, accountId: actor.accountId, inaccessibleAt: null } });
      if (!target) throw new EnvironmentError('ENVIRONMENT_UNAVAILABLE');
      if (target.version !== input.expectedVersion) throw new EnvironmentError('VERSION_CONFLICT');
      const selection = await tx.activeEnvironment.findUnique({ where: { accountId: actor.accountId } });
      if (!selection || selection.contextVersion !== input.contextVersion) throw new EnvironmentError('CONTEXT_CONFLICT');
      const other = await tx.learningEnvironment.findMany({ where: { accountId: actor.accountId, id: { not: target.id }, inaccessibleAt: null }, select: { id: true } });
      const activeTarget = selection.environmentId === target.id;
      if (activeTarget && other.length && !input.replacementEnvironmentId) throw new EnvironmentError('REPLACEMENT_REQUIRED');
      if (activeTarget && input.replacementEnvironmentId && !other.some((row) => row.id === input.replacementEnvironmentId))
        throw new EnvironmentError('REPLACEMENT_INVALID');
      if ((!activeTarget || !other.length) && input.replacementEnvironmentId) throw new EnvironmentError('REPLACEMENT_INVALID');
      await this.auth.consumeReauth(tx, { accountId: actor.accountId, sessionId: actor.sessionId! }, input.reauthenticationGrant, 'ENVIRONMENT_DELETE');
      await tx.$queryRaw`SELECT id FROM learning_environment WHERE id = ${target.id}::uuid FOR UPDATE`;
      const now = this.now();
      const { mediaKeys, audioKeys } = await this.removeOwnedEnvironmentInTransaction(tx, actor.accountId, target.id, now);
      let nextContext = selection.contextVersion;
      let activeEnvironmentId = selection.environmentId;
      if (activeTarget) {
        activeEnvironmentId = input.replacementEnvironmentId;
        const changed = await tx.activeEnvironment.updateMany({ where: { accountId: actor.accountId, contextVersion: input.contextVersion },
          data: { environmentId: activeEnvironmentId, contextVersion: { increment: 1 }, selectedAt: activeEnvironmentId ? now : null } });
        if (changed.count !== 1) throw new EnvironmentError('CONTEXT_CONFLICT');
        nextContext += 1n;
      }
      await tx.learningEnvironment.delete({ where: { id: target.id } });
      const pending = mediaKeys.length > 0;
      const outcome = await tx.environmentDeletionReceipt.create({ data: {
        accountId: actor.accountId, environmentId: target.id, activeEnvironmentId, contextVersionAfter: nextContext,
        status: pending ? 'PENDING_ACTIVE_CLEANUP' : 'COMPLETE_ACTIVE', acceptedAt: now,
        cleanupDueAt: new Date(now.getTime() + DAY), completedAt: pending ? null : now,
        expiresAt: new Date(now.getTime() + (pending ? 31 : 30) * DAY),
      } });
      await tx.operationReceipt.create({ data: { ...receiptKey, requestDigest: digest, outcomeRef: outcome.id,
        status: 'ACCEPTED', expiresAt: outcome.expiresAt } });
      if (pending) await tx.durableJob.create({ data: { jobKind: 'ENVIRONMENT_DELETE_MEDIA', sourceKind: 'ENVIRONMENT_DELETION',
        sourceRef: outcome.id, dedupeKey: `ENVIRONMENT_DELETE_MEDIA:${outcome.id}`, dueAt: now,
        expiresAt: outcome.cleanupDueAt, status: 'PENDING', payloadMinimal: { keys: mediaKeys } } });
      return { state: this.state(outcome), audioKeys };
    }, { maxWait: 15_000, timeout: 30_000 }).then((result) => {
      if ('state' in result) { this.vocabulary.discardLocalAudio(result.audioKeys); return result.state; }
      return result;
    });
  }

  private state(row: { id: string; environmentId: string; activeEnvironmentId: string | null; contextVersionAfter: bigint;
    status: string; acceptedAt: Date; cleanupDueAt: Date; completedAt: Date | null }): EnvironmentDeletionState {
    return { deletionId: row.id, environmentId: row.environmentId, activeEnvironmentId: row.activeEnvironmentId,
      contextVersion: row.contextVersionAfter.toString(), status: row.status as EnvironmentDeletionState['status'],
      acceptedAt: row.acceptedAt.toISOString(), cleanupDueAt: row.cleanupDueAt.toISOString(),
      completedAt: row.completedAt?.toISOString() ?? null };
  }
}
