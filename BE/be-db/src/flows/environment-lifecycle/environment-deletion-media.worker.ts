import { randomUUID } from 'node:crypto';
import { Inject, Injectable, OnModuleDestroy, OnModuleInit } from '@nestjs/common';
import { PrismaService } from '../../platform/persistence/prisma.service';
import { SafeLogger } from '../../platform/observability/safe-logger';
import { CameraService } from '../../modules/camera/camera.service';
import { ENVIRONMENT_DELETE_CLOCK } from './delete-environment.flow';

const DAY = 86_400_000;
const LEASE = 60_000;
const RETRY = 60_000;

@Injectable()
export class EnvironmentDeletionMediaWorker implements OnModuleInit, OnModuleDestroy {
  private timer?: ReturnType<typeof setInterval>;
  private running = false;
  private readonly logger = new SafeLogger();
  constructor(private readonly db: PrismaService, private readonly camera: CameraService,
    @Inject(ENVIRONMENT_DELETE_CLOCK) private readonly now: () => Date) {}

  onModuleInit(): void {
    this.timer = setInterval(() => { void this.tick().catch(() => this.logger.error({ event: 'environment-media-cleanup-cycle-failed' })); }, 30_000);
    this.timer.unref();
  }
  onModuleDestroy(): void { if (this.timer) clearInterval(this.timer); }

  async tick(): Promise<number> {
    if (this.running) return 0;
    this.running = true;
    try {
      const now = this.now();
      await this.db.durableJob.updateMany({ where: { jobKind: 'ENVIRONMENT_DELETE_MEDIA', status: 'RUNNING', leaseUntil: { lte: now },
        attemptCount: { lt: 3 }, expiresAt: { gt: now } }, data: { status: 'PENDING', leaseOwner: null, leaseUntil: null, dueAt: now } });
      await this.db.durableJob.updateMany({ where: { jobKind: 'ENVIRONMENT_DELETE_MEDIA', status: { in: ['PENDING', 'RUNNING'] },
        OR: [{ expiresAt: { lte: now } }, { attemptCount: { gte: 3 }, leaseUntil: { lte: now } }] },
      data: { status: 'FAILED', leaseOwner: null, leaseUntil: null, lastErrorCode: 'CLEANUP_DEADLINE_OR_ATTEMPTS_EXHAUSTED' } });
      const candidates = await this.db.durableJob.findMany({ where: { jobKind: 'ENVIRONMENT_DELETE_MEDIA', status: 'PENDING', dueAt: { lte: now }, expiresAt: { gt: now } },
        orderBy: { dueAt: 'asc' }, take: 10 });
      let completed = 0;
      for (const job of candidates) {
        const owner = randomUUID();
        const claimed = await this.db.durableJob.updateMany({ where: { id: job.id, status: 'PENDING', attemptCount: { lt: 3 } },
          data: { status: 'RUNNING', leaseOwner: owner, leaseUntil: new Date(now.getTime() + LEASE), attemptCount: { increment: 1 } } });
        if (!claimed.count) continue;
        try {
          const keys = (job.payloadMinimal as { keys?: unknown } | null)?.keys;
          if (!Array.isArray(keys) || !keys.every((key) => typeof key === 'string' && /^[0-9a-f-]{36}\.jpg$/iu.test(key)))
            throw new Error('MEDIA_JOB_INVALID');
          await this.camera.removePrivateMedia(keys);
          const finished = this.now();
          if (!job.expiresAt || finished > job.expiresAt) {
            await this.db.durableJob.updateMany({ where: { id: job.id, status: 'RUNNING', leaseOwner: owner },
              data: { status: 'FAILED', leaseOwner: null, leaseUntil: null, lastErrorCode: 'CLEANUP_DEADLINE_MISSED' } });
            continue;
          }
          const didComplete = await this.db.$transaction(async (tx) => {
            const receipt = await tx.environmentDeletionReceipt.findUnique({ where: { id: job.sourceRef } });
            if (!receipt || receipt.status !== 'PENDING_ACTIVE_CLEANUP') {
              await tx.durableJob.deleteMany({ where: { id: job.id, status: 'RUNNING', leaseOwner: owner } });
              return false;
            }
            const changed = await tx.durableJob.deleteMany({ where: { id: job.id, status: 'RUNNING', leaseOwner: owner } });
            if (changed.count !== 1) return false;
            const expiresAt = new Date(finished.getTime() + 30 * DAY);
            await tx.environmentDeletionReceipt.update({ where: { id: receipt.id }, data: {
              status: 'COMPLETE_ACTIVE', completedAt: finished, expiresAt,
            } });
            await tx.operationReceipt.updateMany({ where: { scopeKind: 'ACCOUNT', scopeId: receipt.accountId,
              operationKind: 'DELETE_ENVIRONMENT', outcomeRef: receipt.id }, data: { expiresAt } });
            return true;
          });
          if (didComplete) completed++;
        } catch {
          const failedAt = this.now();
          await this.db.durableJob.updateMany({ where: { id: job.id, status: 'RUNNING', leaseOwner: owner },
            data: { status: job.attemptCount + 1 >= 3 || job.expiresAt && job.expiresAt <= failedAt ? 'FAILED' : 'PENDING',
              dueAt: new Date(failedAt.getTime() + RETRY), leaseOwner: null, leaseUntil: null, lastErrorCode: 'LOCAL_MEDIA_CLEANUP_FAILED' } });
          this.logger.error({ event: 'environment-media-cleanup-failed' });
        }
      }
      const expired = await this.db.environmentDeletionReceipt.findMany({ where: { status: 'COMPLETE_ACTIVE', expiresAt: { lte: now } }, select: { id: true } });
      if (expired.length) await this.db.$transaction(async (tx) => {
        const ids = expired.map((row) => row.id);
        await tx.operationReceipt.deleteMany({ where: { operationKind: 'DELETE_ENVIRONMENT', outcomeRef: { in: ids } } });
        await tx.environmentDeletionReceipt.deleteMany({ where: { id: { in: ids }, status: 'COMPLETE_ACTIVE', expiresAt: { lte: now } } });
      });
      return completed;
    } finally { this.running = false; }
  }
}
