import {
  Inject,
  Optional,
  Injectable,
  OnModuleDestroy,
  OnModuleInit,
} from '@nestjs/common';
import { SafeLogger } from '../../platform/observability/safe-logger';
import { ModerationService } from './moderation.service';

@Injectable()
export class ModerationRetentionWorker
  implements OnModuleInit, OnModuleDestroy
{
  private timer?: ReturnType<typeof setInterval>;
  private running = false;
  private readonly logger = new SafeLogger();
  constructor(
    private readonly moderation: ModerationService,
    @Optional()
    @Inject('D11_REFERENCE_SWEEP')
    private readonly sweep?: () => Promise<number>,
  ) {}

  onModuleInit(): void {
    this.timer = setInterval(() => {
      void this.tick();
    }, 60_000);
    this.timer.unref();
  }
  onModuleDestroy(): void {
    if (this.timer) clearInterval(this.timer);
  }
  async tick(now = new Date()): Promise<number> {
    if (this.running) return 0;
    this.running = true;
    try {
      const cases = await this.moderation.purgeExpiredDeletedTargets(now);
      return cases + (this.sweep ? await this.sweep() : 0);
    } catch {
      this.logger.error({ event: 'moderation-retention-failed' });
      return 0;
    } finally {
      this.running = false;
    }
  }
}
