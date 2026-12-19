import { Injectable, OnModuleDestroy, OnModuleInit } from '@nestjs/common';
import { PrismaService } from '../../platform/persistence/prisma.service';
import { SafeLogger } from '../../platform/observability/safe-logger';

@Injectable()
export class NotificationRetentionWorker implements OnModuleInit, OnModuleDestroy {
  private timer?: ReturnType<typeof setInterval>;
  private running = false;
  private readonly logger = new SafeLogger();
  constructor(private readonly db: PrismaService) {}

  onModuleInit(): void {
    this.timer = setInterval(() => { void this.tick().catch(() => this.logger.error({ event: 'inbox-retention-failed' })); }, 60_000);
    this.timer.unref();
  }
  onModuleDestroy(): void { if (this.timer) clearInterval(this.timer); }

  async tick(now = new Date()): Promise<number> {
    if (this.running) return 0;
    this.running = true;
    try {
      const cutoff = new Date(now.getTime() - 30 * 86_400_000);
      return await this.db.$transaction(async (tx) => {
        const rows = await tx.$queryRaw<{ id: string }[]>`
          SELECT id FROM notification_inbox WHERE created_at <= ${cutoff}
          ORDER BY created_at, id FOR UPDATE SKIP LOCKED LIMIT 100`;
        const ids = rows.map((row) => row.id);
        if (!ids.length) return 0;
        await tx.notificationDelivery.deleteMany({ where: { OR: [
          { inboxId: { in: ids } }, { job: { jobKind: 'NOTIFICATION_DELIVERY', sourceRef: { in: ids } } },
        ] } });
        await tx.durableJob.deleteMany({ where: { jobKind: 'NOTIFICATION_DELIVERY', sourceRef: { in: ids } } });
        await tx.notificationInbox.deleteMany({ where: { id: { in: ids }, createdAt: { lte: cutoff } } });
        return ids.length;
      });
    } finally { this.running = false; }
  }
}
