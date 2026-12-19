import { Inject, Injectable, OnModuleDestroy, OnModuleInit } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import type { CameraRequest, Prisma } from '../../platform/persistence/generated/client';
import { PrismaService } from '../../platform/persistence/prisma.service';
import { SafeLogger } from '../../platform/observability/safe-logger';
import { AccountAccessService } from '../identity-access/account-access.service';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';
import { EnvironmentService } from '../learning-environment/environment.service';
import { OBJECT_DETECTION_PORT, type ObjectDetectionPort } from './ai-ports';
import { CAMERA_CLOCK } from './camera.tokens';
import { CameraMediaStore } from './camera-media.store';
import { validateDetection } from './domain/detection-contract';
import { DetectionProviderError } from './detection-provider.error';

@Injectable()
export class CameraWorker implements OnModuleInit, OnModuleDestroy {
  private timer?: ReturnType<typeof setInterval>;
  private cycle: Promise<void> | null = null;
  private ticks = 0;
  private invalidationCursor: string | null = null;
  private readonly logger = new SafeLogger();

  constructor(
    private readonly prisma: PrismaService,
    private readonly access: AccountAccessService,
    private readonly environments: EnvironmentService,
    private readonly media: CameraMediaStore,
    @Inject(OBJECT_DETECTION_PORT) private readonly detector: ObjectDetectionPort,
    @Inject(CAMERA_CLOCK) private readonly clock: () => Date,
  ) {}

  onModuleInit(): void {
    this.timer = setInterval(() => { void this.tick().catch(() => this.logger.error({ event: 'camera-worker-cycle-failed' })); }, 1000);
    this.timer.unref();
  }

  onModuleDestroy(): void {
    if (this.timer) clearInterval(this.timer);
  }

  tick(): Promise<void> {
    if (this.cycle) return this.cycle;
    this.cycle = this.runCycle().finally(() => { this.cycle = null; });
    return this.cycle;
  }

  private async runCycle(): Promise<void> {
    await this.recoverStalled();
    if (this.ticks % 5 === 0) await this.invalidateStale();
    await this.processPending();
    await this.cleanup();
    if (++this.ticks % 60 === 0) {
      const live = await this.prisma.cameraMedia.findMany({ where: { deletedAt: null }, select: { privateObjectKey: true } });
      await this.media.sweepOrphans(new Set(live.map((item) => item.privateObjectKey)), new Date(Date.now() - 10 * 60_000));
    }
  }

  private async invalidateStale(): Promise<void> {
    const rows = await this.prisma.cameraRequest.findMany({
      where: {
        status: { in: ['PENDING','PROCESSING','DETECTED','FAILED','SELECTED'] },
        useExpiresAt: { gt: this.clock() },
        ...(this.invalidationCursor ? { id: { gt: this.invalidationCursor } } : {}),
      },
      orderBy: { id: 'asc' }, take: 100,
    });
    this.invalidationCursor = rows.length === 100 ? rows[99].id : null;
    for (const item of rows) {
      await this.prisma.$transaction(async (tx) => {
        const current = await tx.cameraRequest.findUnique({ where: { id: item.id } });
        if (!current || !['PENDING','PROCESSING','DETECTED','FAILED','SELECTED'].includes(current.status)) return;
        if (await this.validContext(tx, current)) return;
        const changed = await tx.cameraRequest.updateMany({
          where: { id: current.id, version: current.version, status: current.status },
          data: { status: 'INVALIDATED', version: { increment: 1 }, cleanupDueAt: this.clock(), selectedCandidateId: null },
        });
        if (changed.count) {
          await tx.cameraMedia.updateMany({ where: { requestId: current.id, deletedAt: null }, data: { deleteDueAt: this.clock() } });
          await tx.detectionCandidate.deleteMany({ where: { requestId: current.id } });
        }
      });
    }
  }

  async processPending(): Promise<void> {
    const jobs = await this.prisma.durableJob.findMany({
      where: { jobKind: 'CAMERA_DETECT', status: 'PENDING', dueAt: { lte: this.clock() } },
      orderBy: { dueAt: 'asc' }, take: 10,
    });
    for (const job of jobs) await this.processJob(job.id, job.sourceRef);
  }

  private async recoverStalled(): Promise<void> {
    const stalled = await this.prisma.cameraRequest.findMany({
      where: { status: 'PROCESSING', processingStartedAt: { lte: new Date(this.clock().getTime() - 2 * 60_000) } },
      take: 20,
    });
    for (const item of stalled) {
      await this.prisma.$transaction(async (tx) => {
        const changed = await tx.cameraRequest.updateMany({
          where: { id: item.id, status: 'PROCESSING', version: item.version },
          data: { status: 'FAILED', failureCode: 'OUTCOME_UNKNOWN', version: { increment: 1 } },
        });
        if (changed.count) await tx.durableJob.updateMany({
          where: { sourceRef: item.id, jobKind: 'CAMERA_DETECT', status: 'RUNNING' },
          data: { status: 'FAILED', lastErrorCode: 'OUTCOME_UNKNOWN' },
        });
      });
    }
  }

  private async processJob(jobId: string, requestId: string): Promise<void> {
    const claimed = await this.prisma.$transaction(async (tx) => {
      const changed = await tx.durableJob.updateMany({ where: { id: jobId, status: 'PENDING' }, data: { status: 'RUNNING', attemptCount: { increment: 1 } } });
      if (changed.count !== 1) return null;
      const row = await tx.cameraRequest.findUnique({ where: { id: requestId } });
      if (!row || row.status !== 'PENDING') {
        await tx.durableJob.update({ where: { id: jobId }, data: { status: 'DONE' } });
        return null;
      }
      if (row.useExpiresAt <= this.clock() || !(await this.validContext(tx, row))) {
        await tx.cameraRequest.update({ where: { id: row.id }, data: { status: row.useExpiresAt <= this.clock() ? 'EXPIRED' : 'INVALIDATED', version: { increment: 1 }, cleanupDueAt: this.clock(), selectedCandidateId: null } });
        await tx.cameraMedia.updateMany({ where: { requestId: row.id, deletedAt: null }, data: { deleteDueAt: this.clock() } });
        await tx.durableJob.update({ where: { id: jobId }, data: { status: 'DONE' } });
        return null;
      }
      const updated = await tx.cameraRequest.update({ where: { id: row.id }, data: { status: 'PROCESSING', version: { increment: 1 }, processingStartedAt: this.clock() } });
      return updated;
    });
    if (!claimed) return;
    let result: ReturnType<typeof validateDetection> | null = null;
    let failureCode: string | null = null;
    try {
      const source = await this.prisma.cameraMedia.findUnique({ where: { requestId_variant: { requestId: claimed.id, variant: 'ORIENTED' } } });
      if (!source || source.deletedAt) throw new Error('IMAGE_MISSING');
      const image = await this.media.read(source.privateObjectKey);
      result = validateDetection(await this.detector.detect({ requestId: claimed.id, generation: claimed.generation, orientedJpeg: image, width: claimed.width, height: claimed.height }));
    } catch (error) {
      failureCode = error instanceof DetectionProviderError
        ? error.code === 'PILOT_REQUEST_LIMIT' ? 'AI_QUOTA_EXHAUSTED' : error.code
        : error instanceof Error && error.message === 'DETECTION_INVALID'
          ? 'DETECTION_INVALID' : 'PROVIDER_UNAVAILABLE';
    }
    await this.prisma.$transaction(async (tx) => {
      const row = await tx.cameraRequest.findUnique({ where: { id: requestId } });
      if (!row || row.status !== 'PROCESSING' || row.generation !== claimed.generation) {
        await tx.durableJob.update({ where: { id: jobId }, data: { status: 'DONE' } });
        return;
      }
      if (row.useExpiresAt <= this.clock() || !(await this.validContext(tx, row))) {
        await tx.cameraRequest.update({ where: { id: row.id }, data: { status: row.useExpiresAt <= this.clock() ? 'EXPIRED' : 'INVALIDATED', version: { increment: 1 }, cleanupDueAt: this.clock(), selectedCandidateId: null } });
        await tx.cameraMedia.updateMany({ where: { requestId: row.id, deletedAt: null }, data: { deleteDueAt: this.clock() } });
      } else {
        const status = failureCode ? 'FAILED' : result?.length ? 'DETECTED' : 'NO_RESULT';
        if (result?.length && !failureCode) await tx.detectionCandidate.createMany({ data: result.map((item, index) => ({
          id: randomUUID(), requestId: row.id, instanceOrder: index + 1, instanceKey: item.instanceId,
          label: item.label, boxX1: item.box.x1, boxY1: item.box.y1, boxX2: item.box.x2, boxY2: item.box.y2,
          uncertainty: item.uncertainty,
        })) });
        await tx.cameraRequest.update({ where: { id: row.id }, data: {
          status, version: { increment: 1 },
          failureCode,
          cleanupDueAt: status === 'NO_RESULT' ? this.clock() : row.cleanupDueAt,
        } });
        if (status === 'NO_RESULT') await tx.cameraMedia.updateMany({ where: { requestId: row.id, deletedAt: null }, data: { deleteDueAt: this.clock() } });
      }
      await tx.durableJob.update({ where: { id: jobId }, data: { status: 'DONE' } });
    });
  }

  private async validContext(tx: Prisma.TransactionClient, row: CameraRequest): Promise<boolean> {
    try {
      const actor = { accountId: row.accountId, sessionId: row.originSessionId } as AuthorizedAccountActor;
      await this.access.requireActive(tx, actor);
      await this.environments.assertActiveContextInTransaction(tx, actor, row.environmentId, row.contextVersion);
      return true;
    } catch { return false; }
  }

  async cleanup(): Promise<void> {
    const rows = await this.prisma.cameraMedia.findMany({
      where: { deletedAt: null, OR: [
        { deleteDueAt: { lte: this.clock() } },
        { request: { useExpiresAt: { lte: this.clock() } } },
        { request: { status: { in: ['CANCELED','INVALIDATED','EXPIRED','NO_RESULT'] } } },
      ] }, orderBy: { createdAt: 'asc' }, take: 100,
    });
    for (const item of rows) {
      const row = await this.prisma.$transaction(async (tx) => {
        const currentMedia = await tx.cameraMedia.findUnique({ where: { id: item.id } });
        if (!currentMedia || currentMedia.deletedAt) return null;
        const current = await tx.cameraRequest.findUnique({ where: { id: currentMedia.requestId } });
        if (!current) return null;
        const now = this.clock();
        const expired = current.useExpiresAt <= now;
        const terminal = ['CANCELED','INVALIDATED','EXPIRED','NO_RESULT'].includes(current.status);
        const valid = expired || terminal ? false : await this.validContext(tx, current);
        if (!expired && !terminal && valid && currentMedia.deleteDueAt > now) return null;
        const status = terminal ? current.status : expired ? 'EXPIRED' : 'INVALIDATED';
        await tx.cameraRequest.update({ where: { id: current.id }, data: {
          status, version: { increment: status !== current.status ? 1 : 0 },
          cleanupDueAt: now,
          selectedCandidateId: null,
        } });
        await tx.detectionCandidate.deleteMany({ where: { requestId: current.id } });
        return currentMedia;
      });
      if (!row) continue;
      await this.media.remove(row.privateObjectKey);
      await this.prisma.cameraMedia.updateMany({ where: { id: row.id, deletedAt: null }, data: { deletedAt: this.clock() } });
    }
  }
}
