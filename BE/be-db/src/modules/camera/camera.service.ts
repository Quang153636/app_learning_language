import { createHash, randomUUID } from 'node:crypto';
import { Inject, Injectable } from '@nestjs/common';
import { PrismaService } from '../../platform/persistence/prisma.service';
import type {
  CameraRequest,
  CameraMedia,
  DetectionCandidate,
  Prisma,
} from '../../platform/persistence/generated/client';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';
import { EnvironmentService } from '../learning-environment/environment.service';
import { CAMERA_CLOCK } from './camera.tokens';
import { CameraMediaStore } from './camera-media.store';
import { CameraError } from './camera.error';
import { normalizeCameraImage } from './domain/camera-image';
import type { CameraResponse, SelectionResponse } from './camera-http.dto';

const HOUR = 60 * 60 * 1000;
const DAY = 24 * HOUR;

type CameraWithParts = CameraRequest & {
  media: CameraMedia[];
  detectionCandidates: DetectionCandidate[];
};
export interface SelectedCameraSource {
  accountId: string;
  environmentId: string;
  originSessionId: string;
  contextVersion: bigint;
  requestId: string;
  candidateId: string;
  instanceKey: string;
  label: string;
  box: { x1: number; y1: number; x2: number; y2: number };
  mediaKey: string;
}

function response(
  row: CameraRequest,
  candidates: DetectionCandidate[] = [],
): CameraResponse {
  return {
    requestId: row.id,
    status: row.status,
    version: row.version,
    generation: row.generation,
    useExpiresAt: row.useExpiresAt.toISOString(),
    cleanupDueAt: row.cleanupDueAt.toISOString(),
    width: row.width,
    height: row.height,
    candidates: (row.status === 'DETECTED' || row.status === 'SELECTED'
      ? candidates
      : []
    ).map((item) => ({
      candidateId: item.id,
      label: item.label,
      box: { x1: item.boxX1, y1: item.boxY1, x2: item.boxX2, y2: item.boxY2 },
      uncertainty: item.uncertainty as 'LOW' | 'MEDIUM' | 'HIGH',
    })),
    selectedCandidateId: row.selectedCandidateId,
    failureCode: row.failureCode,
  };
}

@Injectable()
export class CameraService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly environments: EnvironmentService,
    private readonly media: CameraMediaStore,
    @Inject(CAMERA_CLOCK) private readonly clock: () => Date,
  ) {}

  async removeEnvironmentInTransaction(
    tx: Prisma.TransactionClient,
    accountId: string,
    environmentId: string,
  ): Promise<string[]> {
    const requests = await tx.cameraRequest.findMany({
      where: { accountId, environmentId },
      select: { id: true },
    });
    const ids = requests.map((row) => row.id);
    if (!ids.length) return [];
    const media = await tx.cameraMedia.findMany({
      where: { requestId: { in: ids } },
      select: { privateObjectKey: true },
    });
    await tx.durableJob.deleteMany({
      where: { jobKind: 'CAMERA_DETECT', sourceRef: { in: ids } },
    });
    await tx.detectionCandidate.deleteMany({
      where: { requestId: { in: ids } },
    });
    await tx.cameraMedia.deleteMany({ where: { requestId: { in: ids } } });
    await tx.cameraRequest.deleteMany({
      where: { id: { in: ids }, accountId, environmentId },
    });
    return media.map((row) => row.privateObjectKey);
  }

  async removePrivateMedia(keys: readonly string[]): Promise<void> {
    for (const key of keys) await this.media.remove(key);
  }

  async submit(
    actor: AuthorizedAccountActor,
    environmentId: string,
    contextVersion: bigint,
    requestKey: string,
    cloudPurposeAccepted: boolean,
    file: { buffer: Buffer; mimetype: string } | undefined,
    localFixturePurposeAccepted = false,
  ): Promise<CameraResponse> {
    if (!actor.sessionId) throw new CameraError('ORIGINAL_SESSION_REQUIRED');
    if (!cloudPurposeAccepted && !localFixturePurposeAccepted)
      throw new CameraError('CLOUD_CHOICE_REQUIRED');
    if (
      !requestKey ||
      requestKey.length > 200 ||
      Array.from(requestKey).some((character) => {
        const code = character.codePointAt(0)!;
        return code < 32 || code === 127;
      })
    )
      throw new CameraError('IDEMPOTENCY_KEY_INVALID');
    if (!file) throw new CameraError('IMAGE_INVALID');
    const receivedAt = this.clock();
    const image = await normalizeCameraImage(file.buffer, file.mimetype);
    const imageDigest = createHash('sha256').update(image.bytes).digest('hex');
    const digest = createHash('sha256')
      .update(
        JSON.stringify({
          accountId: actor.accountId,
          originSessionId: actor.sessionId,
          environmentId,
          contextVersion: contextVersion.toString(),
          imageDigest,
          ...(localFixturePurposeAccepted
            ? { localFixturePurposeAccepted: true }
            : { cloudPurposeAccepted }),
        }),
      )
      .digest('hex');
    const id = randomUUID();
    let key: string | null = null;
    let committed = false;
    try {
      const result = await this.prisma.$transaction(async (tx) => {
        await this.environments.assertActiveContextInTransaction(
          tx,
          actor,
          environmentId,
          contextVersion,
        );
        const receiptKey = {
          scopeKind: 'ACCOUNT',
          scopeId: actor.accountId,
          operationKind: 'CAMERA_SUBMIT',
          requestKey,
        };
        const existing = await tx.operationReceipt.findUnique({
          where: { scopeKind_scopeId_operationKind_requestKey: receiptKey },
        });
        if (existing) {
          if (existing.requestDigest !== digest)
            throw new CameraError('IDEMPOTENCY_KEY_REUSE');
          if (existing.expiresAt <= receivedAt || !existing.outcomeRef)
            throw new CameraError('RECEIPT_EXPIRED');
          const row = await tx.cameraRequest.findFirst({
            where: {
              id: existing.outcomeRef,
              accountId: actor.accountId,
              environmentId,
              originSessionId: actor.sessionId,
            },
            include: {
              detectionCandidates: { orderBy: { instanceOrder: 'asc' } },
            },
          });
          if (!row) throw new CameraError('REQUEST_UNAVAILABLE');
          if (
            row.useExpiresAt <= receivedAt ||
            ['CANCELED', 'INVALIDATED', 'EXPIRED'].includes(row.status)
          )
            throw new CameraError('IMAGE_EXPIRED');
          return response(row, row.detectionCandidates);
        }
        key = await this.media.write(id, image.bytes);
        const row = await tx.cameraRequest.create({
          data: {
            id,
            accountId: actor.accountId,
            environmentId,
            originSessionId: actor.sessionId!,
            contextVersion,
            imageDigest,
            width: image.width,
            height: image.height,
            status: 'PENDING',
            receivedAt,
            useExpiresAt: new Date(receivedAt.getTime() + HOUR),
            cleanupDueAt: new Date(receivedAt.getTime() + 2 * HOUR),
          },
        });
        await tx.cameraMedia.create({
          data: {
            requestId: id,
            variant: 'ORIENTED',
            privateObjectKey: key!,
            createdAt: receivedAt,
            deleteDueAt: row.cleanupDueAt,
          },
        });
        await tx.operationReceipt.create({
          data: {
            ...receiptKey,
            requestDigest: digest,
            outcomeRef: id,
            status: 'ACCEPTED',
            expiresAt: new Date(receivedAt.getTime() + DAY),
          },
        });
        await tx.durableJob.create({
          data: {
            jobKind: 'CAMERA_DETECT',
            sourceKind: 'CAMERA_REQUEST',
            sourceRef: id,
            dedupeKey: `CAMERA_DETECT:${id}:1`,
            dueAt: receivedAt,
            expiresAt: row.useExpiresAt,
            status: 'PENDING',
          },
        });
        return response(row);
      });
      committed = true;
      return result;
    } catch (error) {
      if (key && !committed) await this.media.remove(key);
      throw error;
    }
  }

  async read(
    actor: AuthorizedAccountActor,
    requestId: string,
    contextVersion: bigint,
  ): Promise<CameraResponse> {
    return this.prisma.$transaction(async (tx) => {
      const row = await this.requireContext(
        tx,
        actor,
        requestId,
        contextVersion,
      );
      if (
        row.useExpiresAt <= this.clock() &&
        !['CANCELED', 'INVALIDATED', 'EXPIRED'].includes(row.status)
      )
        return response(
          await tx.cameraRequest.update({
            where: { id: row.id },
            data: {
              status: 'EXPIRED',
              version: { increment: 1 },
              cleanupDueAt: this.clock(),
              selectedCandidateId: null,
            },
          }),
        );
      return response(row, row.detectionCandidates);
    });
  }

  async retry(
    actor: AuthorizedAccountActor,
    requestId: string,
    contextVersion: bigint,
    expectedVersion: number,
  ): Promise<CameraResponse> {
    return this.prisma.$transaction(async (tx) => {
      const row = await this.requireContext(
        tx,
        actor,
        requestId,
        contextVersion,
      );
      if (
        row.useExpiresAt <= this.clock() ||
        !row.media.some((item) => !item.deletedAt)
      )
        throw new CameraError('IMAGE_EXPIRED');
      if (row.version !== expectedVersion)
        throw new CameraError('VERSION_CONFLICT');
      if (row.status !== 'FAILED')
        throw new CameraError('OUTCOME_NOT_RECONCILED');
      if (row.failureCode === 'OUTCOME_UNKNOWN')
        throw new CameraError('OUTCOME_NOT_RECONCILED');
      const generation = row.generation + 1;
      await tx.detectionCandidate.deleteMany({ where: { requestId: row.id } });
      const updated = await tx.cameraRequest.update({
        where: { id: row.id },
        data: {
          status: 'PENDING',
          generation,
          version: { increment: 1 },
          failureCode: null,
          selectedCandidateId: null,
          processingStartedAt: null,
        },
      });
      await tx.durableJob.create({
        data: {
          jobKind: 'CAMERA_DETECT',
          sourceKind: 'CAMERA_REQUEST',
          sourceRef: row.id,
          dedupeKey: `CAMERA_DETECT:${row.id}:${generation}`,
          dueAt: this.clock(),
          expiresAt: row.useExpiresAt,
          status: 'PENDING',
        },
      });
      return response(updated);
    });
  }

  async cancel(
    actor: AuthorizedAccountActor,
    requestId: string,
    contextVersion: bigint,
    expectedVersion: number,
  ): Promise<void> {
    await this.prisma.$transaction(async (tx) => {
      const row = await this.requireContext(
        tx,
        actor,
        requestId,
        contextVersion,
      );
      if (row.status === 'CANCELED') return;
      if (row.version !== expectedVersion)
        throw new CameraError('VERSION_CONFLICT');
      await tx.cameraRequest.update({
        where: { id: row.id },
        data: {
          status: 'CANCELED',
          version: { increment: 1 },
          cleanupDueAt: this.clock(),
          selectedCandidateId: null,
        },
      });
      await tx.cameraMedia.updateMany({
        where: { requestId: row.id, deletedAt: null },
        data: { deleteDueAt: this.clock() },
      });
      await tx.detectionCandidate.deleteMany({ where: { requestId: row.id } });
    });
  }

  async select(
    actor: AuthorizedAccountActor,
    requestId: string,
    contextVersion: bigint,
    expectedVersion: number,
    candidateId: string,
  ): Promise<SelectionResponse> {
    return this.prisma.$transaction(async (tx) => {
      const row = await this.requireContext(
        tx,
        actor,
        requestId,
        contextVersion,
      );
      if (
        row.useExpiresAt <= this.clock() ||
        !row.media.some((item) => !item.deletedAt)
      )
        throw new CameraError('IMAGE_EXPIRED');
      if (row.status !== 'DETECTED' && row.status !== 'SELECTED')
        throw new CameraError('CANDIDATE_INVALID');
      const candidate = row.detectionCandidates.find(
        (item) => item.id === candidateId,
      );
      if (!candidate) throw new CameraError('CANDIDATE_INVALID');
      if (
        row.status === 'DETECTED' ||
        row.selectedCandidateId !== candidateId
      ) {
        if (row.version !== expectedVersion)
          throw new CameraError('VERSION_CONFLICT');
        await tx.cameraRequest.update({
          where: { id: row.id },
          data: {
            status: 'SELECTED',
            selectedCandidateId: candidateId,
            version: { increment: 1 },
          },
        });
      }
      return {
        requestId,
        candidateId,
        label: candidate.label,
        box: {
          x1: candidate.boxX1,
          y1: candidate.boxY1,
          x2: candidate.boxX2,
          y2: candidate.boxY2,
        },
        uncertainty: candidate.uncertainty as 'LOW' | 'MEDIUM' | 'HIGH',
      };
    });
  }

  async selectedSourceInTransaction(
    tx: Prisma.TransactionClient,
    actor: AuthorizedAccountActor,
    requestId: string,
    contextVersion: bigint,
    candidateId: string,
  ): Promise<SelectedCameraSource> {
    const row = await this.requireContext(tx, actor, requestId, contextVersion);
    const candidate = row.detectionCandidates.find(
      (item) => item.id === candidateId,
    );
    const asset = row.media.find(
      (item) => item.variant === 'ORIENTED' && !item.deletedAt,
    );
    if (row.useExpiresAt <= this.clock() || !asset)
      throw new CameraError('IMAGE_EXPIRED');
    if (
      row.status !== 'SELECTED' ||
      row.selectedCandidateId !== candidateId ||
      !candidate
    )
      throw new CameraError('CANDIDATE_INVALID');
    return {
      accountId: row.accountId,
      environmentId: row.environmentId,
      originSessionId: row.originSessionId,
      contextVersion: row.contextVersion,
      requestId,
      candidateId,
      instanceKey: candidate.instanceKey,
      label: candidate.label,
      box: {
        x1: candidate.boxX1,
        y1: candidate.boxY1,
        x2: candidate.boxX2,
        y2: candidate.boxY2,
      },
      mediaKey: asset.privateObjectKey,
    };
  }

  async selectedSource(
    actor: AuthorizedAccountActor,
    requestId: string,
    contextVersion: bigint,
    candidateId: string,
  ): Promise<SelectedCameraSource & { orientedJpeg: Buffer }> {
    const source = await this.prisma.$transaction((tx) =>
      this.selectedSourceInTransaction(
        tx,
        actor,
        requestId,
        contextVersion,
        candidateId,
      ),
    );
    const orientedJpeg = await this.media.read(source.mediaKey);
    return { ...source, orientedJpeg };
  }

  private async requireContext(
    tx: Prisma.TransactionClient,
    actor: AuthorizedAccountActor,
    requestId: string,
    contextVersion: bigint,
  ): Promise<CameraWithParts> {
    const row = await tx.cameraRequest.findFirst({
      where: {
        id: requestId,
        accountId: actor.accountId,
        originSessionId: actor.sessionId,
      },
      include: {
        media: true,
        detectionCandidates: { orderBy: { instanceOrder: 'asc' } },
      },
    });
    if (!row) throw new CameraError('REQUEST_UNAVAILABLE');
    if (row.contextVersion !== contextVersion)
      throw new CameraError('CONTEXT_INVALIDATED');
    await this.environments.assertActiveContextInTransaction(
      tx,
      actor,
      row.environmentId,
      contextVersion,
    );
    return row;
  }
}
