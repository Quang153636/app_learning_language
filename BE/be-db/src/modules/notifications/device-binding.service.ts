import { Injectable } from '@nestjs/common';
import { createCipheriv, createDecipheriv, createHmac, randomBytes } from 'node:crypto';
import { PrismaService } from '../../platform/persistence/prisma.service';
import type { Prisma } from '../../platform/persistence/generated/client';
import { AccountAccessService } from '../identity-access/account-access.service';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';

const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/iu;
export class DeviceBindingError extends Error {
  constructor(public readonly code: 'BINDING_DISABLED' | 'BINDING_INVALID' | 'BINDING_UNAVAILABLE' | 'BINDING_CONFLICT' | 'VERSION_CONFLICT') { super(code); }
}
export type DeviceBindingState = { deviceId: string; tokenVersion: number; active: boolean; osPermissionReported: boolean };
export type EligiblePushBinding = { id: string; deviceId: string; tokenVersion: number; token: string };

@Injectable()
export class DeviceBindingService {
  private readonly cipherKey?: Buffer;
  private readonly digestKey?: Buffer;
  constructor(private readonly db: PrismaService, private readonly access: AccountAccessService, key?: Buffer) {
    if (key) {
      if (key.length !== 32) throw new DeviceBindingError('BINDING_INVALID');
      this.cipherKey = createHmac('sha256', key).update('LINGOLENS_PUSH_CIPHER_V1').digest();
      this.digestKey = createHmac('sha256', key).update('LINGOLENS_PUSH_DIGEST_V1').digest();
    }
  }

  async invalidateAccountInTransaction(tx: Prisma.TransactionClient, accountId: string, now: Date): Promise<void> {
    await tx.devicePushBinding.updateMany({ where: { accountId }, data: { invalidatedAt: now,
      pushAddressCiphertext: Buffer.alloc(0), pushAddressDigest: '' } });
  }


  async removeAccountInTransaction(tx: Prisma.TransactionClient, accountId: string): Promise<void> {
    const ids = (await tx.devicePushBinding.findMany({ where: { accountId }, select: { id: true } })).map((row) => row.id);
    if (ids.length) {
      const deliveries = await tx.notificationDelivery.findMany({ where: { deviceBindingId: { in: ids } }, select: { jobId: true } });
      await tx.notificationDelivery.deleteMany({ where: { deviceBindingId: { in: ids } } });
      await tx.durableJob.deleteMany({ where: { id: { in: deliveries.map((row) => row.jobId) } } });
    }
    await tx.devicePushBinding.deleteMany({ where: { accountId } });
  }

  async bind(actor: AuthorizedAccountActor, deviceId: string, token: string, osPermissionReported: boolean,
    expectedVersion: number): Promise<DeviceBindingState> {
    this.requireEnabled(); this.validate(actor, deviceId, expectedVersion);
    if (typeof token !== 'string' || !/^[\x21-\x7e]{32,4096}$/u.test(token) || typeof osPermissionReported !== 'boolean')
      throw new DeviceBindingError('BINDING_INVALID');
    const digest = createHmac('sha256', this.digestKey!).update(token).digest('hex');
    try {
      return await this.db.$transaction(async (tx) => {
        await this.access.requireActive(tx, actor);
        const now = new Date();
        const other = await tx.devicePushBinding.findMany({ where: { invalidatedAt: null,
          OR: [{ deviceKey: deviceId }, { pushAddressDigest: digest }] }, include: { session: true, account: true } });
        for (const row of other) {
          if (row.accountId === actor.accountId && row.deviceKey === deviceId) continue;
          const live = row.account.status === 'ACTIVE' && !row.account.inaccessibleAt && !row.session.revokedAt &&
            row.session.issuedAt <= now && row.session.absoluteExpiresAt > now &&
            now.getTime() < row.session.lastUserActivityAt.getTime() + row.session.idleSeconds * 1000;
          if (live) throw new DeviceBindingError('BINDING_CONFLICT');
          await tx.devicePushBinding.update({ where: { id: row.id }, data: { invalidatedAt: now,
            pushAddressCiphertext: Buffer.alloc(0), pushAddressDigest: '' } });
        }
        const current = await tx.devicePushBinding.findUnique({ where: { accountId_deviceKey: { accountId: actor.accountId, deviceKey: deviceId } } });
        if ((current?.tokenVersion ?? 0) !== expectedVersion) throw new DeviceBindingError('VERSION_CONFLICT');
        const nextVersion = expectedVersion + 1;
        const ciphertext = this.encrypt(actor.accountId, deviceId, nextVersion, token);
        const row = current
          ? await tx.devicePushBinding.update({ where: { id: current.id }, data: { sessionId: actor.sessionId!, tokenVersion: nextVersion,
            pushAddressCiphertext: ciphertext, pushAddressDigest: digest, osPermissionReported, permissionReportedAt: now,
            validAt: now, invalidatedAt: null } })
          : await tx.devicePushBinding.create({ data: { accountId: actor.accountId, sessionId: actor.sessionId!, deviceKey: deviceId,
            tokenVersion: nextVersion, pushAddressCiphertext: ciphertext, pushAddressDigest: digest, osPermissionReported,
            permissionReportedAt: now, validAt: now } });
        return { deviceId, tokenVersion: row.tokenVersion, active: true, osPermissionReported: row.osPermissionReported };
      });
    } catch (error) {
      if (error instanceof DeviceBindingError) throw error;
      if (typeof error === 'object' && error && 'code' in error && error.code === 'P2002') throw new DeviceBindingError('BINDING_CONFLICT');
      throw error;
    }
  }

  async state(actor: AuthorizedAccountActor, deviceId: string): Promise<DeviceBindingState> {
    this.validate(actor, deviceId);
    return this.db.$transaction(async (tx) => {
      await this.access.requireActive(tx, actor);
      const row = await tx.devicePushBinding.findUnique({ where: { accountId_deviceKey: { accountId: actor.accountId, deviceKey: deviceId } }, include: { session: true } });
      if (!row) return { deviceId, tokenVersion: 0, active: false, osPermissionReported: false };
      const now = new Date();
      const active = !row.invalidatedAt && !row.session.revokedAt && row.session.issuedAt <= now && row.session.absoluteExpiresAt > now &&
        now.getTime() < row.session.lastUserActivityAt.getTime() + row.session.idleSeconds * 1000;
      return { deviceId, tokenVersion: row.tokenVersion, active, osPermissionReported: active && row.osPermissionReported };
    });
  }

  async revoke(actor: AuthorizedAccountActor, deviceId: string, expectedVersion: number): Promise<DeviceBindingState> {
    this.validate(actor, deviceId, expectedVersion);
    return this.db.$transaction(async (tx) => {
      await this.access.requireActive(tx, actor);
      const row = await tx.devicePushBinding.findUnique({ where: { accountId_deviceKey: { accountId: actor.accountId, deviceKey: deviceId } } });
      if (!row) throw new DeviceBindingError('BINDING_UNAVAILABLE');
      if (row.tokenVersion !== expectedVersion) throw new DeviceBindingError('VERSION_CONFLICT');
      if (row.invalidatedAt) return { deviceId, tokenVersion: row.tokenVersion, active: false, osPermissionReported: false };
      const updated = await tx.devicePushBinding.update({ where: { id: row.id }, data: { tokenVersion: { increment: 1 },
        invalidatedAt: new Date(), pushAddressCiphertext: Buffer.alloc(0), pushAddressDigest: '' } });
      return { deviceId, tokenVersion: updated.tokenVersion, active: false, osPermissionReported: false };
    });
  }

  async eligibleBindings(accountId: string, now: Date): Promise<EligiblePushBinding[]> {
    if (!this.cipherKey || !this.digestKey || !uuid.test(accountId)) return [];
    return this.db.$transaction(async (tx) => {
      const account = await tx.account.findUnique({ where: { id: accountId }, select: { status: true, inaccessibleAt: true } });
      const rows = await tx.devicePushBinding.findMany({ where: { accountId, invalidatedAt: null }, include: { session: true } });
      const eligible: EligiblePushBinding[] = [];
      for (const row of rows) {
        const live = account?.status === 'ACTIVE' && !account.inaccessibleAt && row.osPermissionReported &&
          !row.session.revokedAt && row.session.issuedAt <= now && row.session.absoluteExpiresAt > now &&
          now.getTime() < row.session.lastUserActivityAt.getTime() + row.session.idleSeconds * 1000;
        if (!live) {
          if (!account || account.status !== 'ACTIVE' || account.inaccessibleAt || row.session.revokedAt || row.session.absoluteExpiresAt <= now ||
            now.getTime() >= row.session.lastUserActivityAt.getTime() + row.session.idleSeconds * 1000)
            await tx.devicePushBinding.update({ where: { id: row.id }, data: { invalidatedAt: now,
              pushAddressCiphertext: Buffer.alloc(0), pushAddressDigest: '' } });
          continue;
        }
        try { eligible.push({ id: row.id, deviceId: row.deviceKey, tokenVersion: row.tokenVersion,
          token: this.decrypt(row.accountId, row.deviceKey, row.tokenVersion, Buffer.from(row.pushAddressCiphertext)) }); }
        catch { await tx.devicePushBinding.update({ where: { id: row.id }, data: { invalidatedAt: now,
          pushAddressCiphertext: Buffer.alloc(0), pushAddressDigest: '' } }); }
      }
      return eligible;
    });
  }

  async invalidateByProvider(bindingId: string, tokenVersion: number, now: Date): Promise<void> {
    if (!uuid.test(bindingId) || !Number.isSafeInteger(tokenVersion) || tokenVersion < 1) return;
    await this.db.devicePushBinding.updateMany({ where: { id: bindingId, tokenVersion, invalidatedAt: null },
      data: { invalidatedAt: now, pushAddressCiphertext: Buffer.alloc(0), pushAddressDigest: '' } });
  }

  private validate(actor: AuthorizedAccountActor, deviceId: string, expectedVersion?: number): void {
    if (!actor.sessionId || !uuid.test(actor.accountId) || !uuid.test(actor.sessionId) || !uuid.test(deviceId) ||
      (expectedVersion !== undefined && (!Number.isSafeInteger(expectedVersion) || expectedVersion < 0 || expectedVersion >= 2_147_483_647)))
      throw new DeviceBindingError('BINDING_INVALID');
  }
  private requireEnabled(): void { if (!this.cipherKey || !this.digestKey) throw new DeviceBindingError('BINDING_DISABLED'); }
  private encrypt(accountId: string, deviceId: string, version: number, token: string): Uint8Array<ArrayBuffer> {
    const nonce = randomBytes(12); const cipher = createCipheriv('aes-256-gcm', this.cipherKey!, nonce);
    cipher.setAAD(Buffer.from(`${accountId}:${deviceId}:${version}`));
    const encrypted = Buffer.concat([cipher.update(token, 'utf8'), cipher.final()]);
    return new Uint8Array(Buffer.concat([nonce, cipher.getAuthTag(), encrypted]));
  }
  private decrypt(accountId: string, deviceId: string, version: number, blob: Buffer): string {
    if (blob.length < 28) throw new DeviceBindingError('BINDING_INVALID');
    const decipher = createDecipheriv('aes-256-gcm', this.cipherKey!, blob.subarray(0, 12));
    decipher.setAAD(Buffer.from(`${accountId}:${deviceId}:${version}`));
    decipher.setAuthTag(blob.subarray(12, 28));
    return Buffer.concat([decipher.update(blob.subarray(28)), decipher.final()]).toString('utf8');
  }
}
