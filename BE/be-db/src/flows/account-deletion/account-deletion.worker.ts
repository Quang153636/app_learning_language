import { randomUUID } from 'node:crypto';
import { Inject, Injectable, OnModuleDestroy, OnModuleInit } from '@nestjs/common';
import type { Prisma } from '../../platform/persistence/generated/client';
import { PrismaService } from '../../platform/persistence/prisma.service';
import { SafeLogger } from '../../platform/observability/safe-logger';
import { DeleteEnvironmentFlow } from '../environment-lifecycle/delete-environment.flow';
import { EnvironmentService } from '../../modules/learning-environment/environment.service';
import { ProfileService } from '../../modules/profile/profile.service';
import { ModerationService } from '../../modules/moderation/moderation.service';
import { CommunityBlockService } from '../../modules/community/community-block.service';
import { NotificationService } from '../../modules/notifications/notification.service';
import { DeviceBindingService } from '../../modules/notifications/device-binding.service';
import { PracticeProgressService } from '../../modules/progress/practice-progress.service';
import { AuthService } from '../../modules/identity-access/auth.service';
import { CameraService } from '../../modules/camera/camera.service';
import { VocabularyItemService } from '../../modules/vocabulary/vocabulary-item.service';
import { ACCOUNT_DELETION_CLOCK } from './account-deletion.flow';

const DAY = 86_400_000;
const LEASE = 150_000;
const RETRY = 60_000;
const MAX_ATTEMPTS = 3;
const keyPattern = /^[0-9a-f-]{36}\.jpg$/iu;

@Injectable()
export class AccountDeletionWorker implements OnModuleInit, OnModuleDestroy {
  private timer?: ReturnType<typeof setInterval>;
  private running = false;
  private readonly logger = new SafeLogger();
  constructor(private readonly db: PrismaService, private readonly environments: EnvironmentService,
    private readonly environmentFlow: DeleteEnvironmentFlow, private readonly moderation: ModerationService,
    private readonly communityBlocks: CommunityBlockService, private readonly notifications: NotificationService,
    private readonly bindings: DeviceBindingService, private readonly progress: PracticeProgressService,
    private readonly profile: ProfileService, private readonly auth: AuthService,
    private readonly camera: CameraService, private readonly vocabulary: VocabularyItemService,
    @Inject(ACCOUNT_DELETION_CLOCK) private readonly now: () => Date) {}

  onModuleInit(): void {
    this.timer = setInterval(() => { void this.tick().catch(() => this.logger.error({ event: 'account-deletion-cycle-failed' })); }, 30_000);
    this.timer.unref();
  }
  onModuleDestroy(): void { if (this.timer) clearInterval(this.timer); }

  async tick(): Promise<number> {
    if (this.running) return 0;
    this.running = true;
    try {
      const now = this.now();
      await this.db.durableJob.updateMany({ where: { jobKind: 'ACCOUNT_DELETE_ACTIVE', status: 'RUNNING',
        leaseUntil: { lte: now }, attemptCount: { lt: MAX_ATTEMPTS }, expiresAt: { gt: now } },
      data: { status: 'PENDING', leaseOwner: null, leaseUntil: null, dueAt: now } });
      const expired = await this.db.durableJob.findMany({ where: { jobKind: 'ACCOUNT_DELETE_ACTIVE',
        status: { in: ['PENDING', 'RUNNING'] }, OR: [ { expiresAt: { lte: now } },
          { attemptCount: { gte: MAX_ATTEMPTS }, leaseUntil: { lte: now } } ] }, select: { id: true, sourceRef: true } });
      for (const row of expired) await this.fail(row.id, row.sourceRef, 'CLEANUP_DEADLINE_OR_ATTEMPTS_EXHAUSTED');
      const jobs = await this.db.durableJob.findMany({ where: { jobKind: 'ACCOUNT_DELETE_ACTIVE', status: 'PENDING',
        dueAt: { lte: now }, expiresAt: { gt: now }, attemptCount: { lt: MAX_ATTEMPTS } },
      orderBy: { dueAt: 'asc' }, take: 10 });
      let completed = 0;
      for (const job of jobs) {
        const owner = randomUUID();
        const claim = await this.db.durableJob.updateMany({ where: { id: job.id, status: 'PENDING',
          attemptCount: { lt: MAX_ATTEMPTS } }, data: { status: 'RUNNING', leaseOwner: owner,
          leaseUntil: new Date(this.now().getTime() + LEASE), attemptCount: { increment: 1 } } });
        if (!claim.count) continue;
        try {
          const receipt = await this.db.accountDeletionRequest.findUnique({ where: { id: job.sourceRef } });
          if (!receipt || !['PENDING_ACTIVE_CLEANUP', 'PENDING_MEDIA_CLEANUP'].includes(receipt.status)) {
            await this.db.durableJob.deleteMany({ where: { id: job.id, status: 'RUNNING', leaseOwner: owner } });
            continue;
          }
          if (receipt.activeDataDueAt <= this.now()) { await this.fail(job.id, receipt.id, 'CLEANUP_DEADLINE_MISSED'); continue; }
          if (receipt.status === 'PENDING_ACTIVE_CLEANUP') {
            const result = await this.removeActive(job.id, owner, receipt.id, receipt.accountId);
            this.vocabulary.discardLocalAudio(result.audioKeys);
            if (!result.mediaPending) { completed++; continue; }
          } else {
            const keys = (job.payloadMinimal as { keys?: unknown } | null)?.keys;
            if (!Array.isArray(keys) || !keys.every((key) => typeof key === 'string' && keyPattern.test(key)))
              throw new Error('MEDIA_JOB_INVALID');
            await this.camera.removePrivateMedia(keys);
            if (await this.completeMedia(job.id, owner, receipt.id)) completed++;
          }
        } catch {
          await this.retryOrFail(job.id, owner, job.sourceRef);
          this.logger.error({ event: 'account-deletion-attempt-failed' });
        }
      }
      await this.purgeExpiredReceipts(this.now());
      return completed;
    } finally { this.running = false; }
  }

  private async removeActive(jobId: string, leaseOwner: string, receiptId: string, accountId: string | null):
    Promise<{ mediaPending: boolean; audioKeys: string[] }> {
    if (!accountId) throw new Error('ACCOUNT_DELETION_STATE_INVALID');
    return this.db.$transaction(async (tx: Prisma.TransactionClient) => {
      const locked = await tx.$queryRaw<{ id: string }[]>`SELECT id FROM account WHERE id = ${accountId}::uuid AND status = 'DELETING' FOR UPDATE`;
      if (locked.length !== 1) throw new Error('ACCOUNT_DELETION_STATE_INVALID');
      const receipt = await tx.accountDeletionRequest.findUniqueOrThrow({ where: { id: receiptId } });
      if (receipt.status !== 'PENDING_ACTIVE_CLEANUP' || receipt.accountId !== accountId || receipt.activeDataDueAt <= this.now())
        throw new Error('ACCOUNT_DELETION_STATE_INVALID');
      const oldEnvReceipts = await tx.environmentDeletionReceipt.findMany({ where: { accountId }, select: { id: true, status: true } });
      const oldIds = oldEnvReceipts.map((row) => row.id);
      const oldMediaJobs = await tx.durableJob.findMany({ where: { jobKind: 'ENVIRONMENT_DELETE_MEDIA',
        sourceRef: { in: oldIds } }, select: { sourceRef: true, payloadMinimal: true } });
      for (const prior of oldEnvReceipts) if (prior.status === 'PENDING_ACTIVE_CLEANUP' &&
        !oldMediaJobs.some((row) => row.sourceRef === prior.id)) throw new Error('PRIOR_MEDIA_CLEANUP_UNCERTAIN');
      const oldKeys = oldMediaJobs.flatMap((row) => {
        const keys = (row.payloadMinimal as { keys?: unknown } | null)?.keys;
        if (!Array.isArray(keys) || !keys.every((key) => typeof key === 'string' && keyPattern.test(key)))
          throw new Error('MEDIA_JOB_INVALID');
        return keys as string[];
      });
      const envs = await tx.learningEnvironment.findMany({ where: { accountId }, select: { id: true }, orderBy: { id: 'asc' } });
      const mediaKeys = [...oldKeys];
      const audioKeys: string[] = [];
      for (const env of envs) {
        const removed = await this.environmentFlow.removeOwnedEnvironmentInTransaction(tx, accountId, env.id, this.now(), true);
        mediaKeys.push(...removed.mediaKeys);
        audioKeys.push(...removed.audioKeys);
      }
      // Account precedence: report/review audit involving this Account does not
      // outlive the seven-day active-data limit. Other authors' hidden state stays.
      await this.moderation.removeAccountCasesInTransaction(tx, accountId);
      await this.notifications.removeAccountInTransaction(tx, accountId);
      await this.bindings.removeAccountInTransaction(tx, accountId);
      await this.communityBlocks.removeAccountInTransaction(tx, accountId);
      await this.profile.removeAccountInTransaction(tx, accountId);
      await this.progress.removeAccountCalendarInTransaction(tx, accountId);
      await this.environments.removeAccountEnvironmentsInTransaction(tx, accountId);
      await tx.durableJob.deleteMany({ where: { jobKind: 'ENVIRONMENT_DELETE_MEDIA', sourceRef: { in: oldIds } } });
      await tx.operationReceipt.deleteMany({ where: { scopeKind: 'ACCOUNT', scopeId: accountId,
        operationKind: { not: 'DELETE_ACCOUNT' } } });
      await tx.environmentDeletionReceipt.deleteMany({ where: { accountId } });
      await this.auth.removeAccountInTransaction(tx, accountId);
      const finished = this.now();
      if (finished > receipt.activeDataDueAt) throw new Error('ACCOUNT_DELETION_DEADLINE_MISSED');
      const changed = await tx.durableJob.updateMany({ where: { id: jobId, status: 'RUNNING', leaseOwner },
        data: mediaKeys.length ? { status: 'PENDING', leaseOwner: null, leaseUntil: null, dueAt: finished,
          payloadMinimal: { keys: [...new Set(mediaKeys)] } } : { status: 'COMPLETE', leaseOwner: null, leaseUntil: null,
          payloadMinimal: {} } });
      if (changed.count !== 1) throw new Error('ACCOUNT_DELETION_LEASE_LOST');
      const expiresAt = new Date(finished.getTime() + 30 * DAY);
      await tx.accountDeletionRequest.update({ where: { id: receiptId }, data: mediaKeys.length
        ? { status: 'PENDING_MEDIA_CLEANUP', version: { increment: 1 } }
        : { status: 'COMPLETE_ACTIVE', completedAt: finished, expiresAt, version: { increment: 1 } } });
      if (!mediaKeys.length) await tx.operationReceipt.updateMany({ where: { operationKind: 'DELETE_ACCOUNT', outcomeRef: receiptId },
        data: { expiresAt } });
      return { mediaPending: mediaKeys.length > 0, audioKeys };
    }, { maxWait: 15_000, timeout: 120_000 });
  }

  private async completeMedia(jobId: string, owner: string, receiptId: string): Promise<boolean> {
    const finished = this.now();
    return this.db.$transaction(async (tx) => {
      const receipt = await tx.accountDeletionRequest.findUnique({ where: { id: receiptId } });
      if (!receipt || receipt.status !== 'PENDING_MEDIA_CLEANUP' || finished > receipt.activeDataDueAt) return false;
      const changed = await tx.durableJob.updateMany({ where: { id: jobId, status: 'RUNNING', leaseOwner: owner },
        data: { status: 'COMPLETE', leaseOwner: null, leaseUntil: null, payloadMinimal: {} } });
      if (!changed.count) return false;
      const expiresAt = new Date(finished.getTime() + 30 * DAY);
      await tx.accountDeletionRequest.update({ where: { id: receiptId }, data: { status: 'COMPLETE_ACTIVE',
        completedAt: finished, expiresAt, version: { increment: 1 } } });
      await tx.operationReceipt.updateMany({ where: { operationKind: 'DELETE_ACCOUNT', outcomeRef: receiptId },
        data: { expiresAt } });
      return true;
    });
  }

  private async retryOrFail(jobId: string, owner: string, receiptId: string): Promise<void> {
    const now = this.now();
    const job = await this.db.durableJob.findUnique({ where: { id: jobId } });
    if (!job || job.status !== 'RUNNING' || job.leaseOwner !== owner) return;
    if (job.attemptCount >= MAX_ATTEMPTS || !job.expiresAt || job.expiresAt <= now) {
      await this.fail(jobId, receiptId, 'CLEANUP_ATTEMPTS_EXHAUSTED');
      return;
    }
    await this.db.durableJob.updateMany({ where: { id: jobId, status: 'RUNNING', leaseOwner: owner }, data: {
      status: 'PENDING', dueAt: new Date(now.getTime() + RETRY), leaseOwner: null, leaseUntil: null,
      lastErrorCode: 'ACCOUNT_CLEANUP_FAILED',
    } });
  }

  private async fail(jobId: string, receiptId: string, code: string): Promise<void> {
    await this.db.$transaction(async (tx) => {
      await tx.durableJob.updateMany({ where: { id: jobId, jobKind: 'ACCOUNT_DELETE_ACTIVE',
        status: { in: ['PENDING', 'RUNNING'] } }, data: { status: 'FAILED', leaseOwner: null,
          leaseUntil: null, lastErrorCode: code } });
      await tx.accountDeletionRequest.updateMany({ where: { id: receiptId,
        status: { in: ['PENDING_ACTIVE_CLEANUP', 'PENDING_MEDIA_CLEANUP'] } },
      data: { status: 'FAILED_ACTIVE_CLEANUP', version: { increment: 1 } } });
    });
  }

  private async purgeExpiredReceipts(now: Date): Promise<void> {
    // Failed cleanup is an unresolved incident, not a completed deletion.
    // Keep the minimal receipt until an authorized repair path is designed.
    const rows = await this.db.accountDeletionRequest.findMany({ where: { expiresAt: { lte: now },
      status: 'COMPLETE_ACTIVE' }, select: { id: true }, take: 100 });
    if (!rows.length) return;
    const ids = rows.map((row) => row.id);
    await this.db.$transaction(async (tx) => {
      await tx.operationReceipt.deleteMany({ where: { operationKind: 'DELETE_ACCOUNT', outcomeRef: { in: ids } } });
      await tx.durableJob.deleteMany({ where: { jobKind: 'ACCOUNT_DELETE_ACTIVE', sourceRef: { in: ids },
        status: { in: ['COMPLETE', 'FAILED'] } } });
      await tx.accountDeletionRequest.deleteMany({ where: { id: { in: ids }, expiresAt: { lte: now },
        status: 'COMPLETE_ACTIVE' } });
    });
  }
}
