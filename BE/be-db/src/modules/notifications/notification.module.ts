import { Module } from '@nestjs/common';
import { PersistenceModule } from '../../platform/persistence/persistence.module';
import { IdentityAccessModule } from '../identity-access/identity-access.module';
import { NotificationPreferenceController } from './notification-preference.controller';
import { NotificationService } from './notification.service';
import { LearningEnvironmentModule } from '../learning-environment/learning-environment.module';
import { ProgressModule } from '../progress/progress.module';
import { NotificationDigestScheduler } from './notification-digest.scheduler';
import { NotificationDigestWorker } from './notification-digest.worker';
import { DeviceBindingService } from './device-binding.service';
import { PrismaService } from '../../platform/persistence/prisma.service';
import { AccountAccessService } from '../identity-access/account-access.service';
import { NotificationRetentionWorker } from './notification-retention.worker';

@Module({
  imports: [PersistenceModule, IdentityAccessModule, LearningEnvironmentModule, ProgressModule],
  controllers: [NotificationPreferenceController],
  providers: [NotificationService, NotificationDigestScheduler, NotificationDigestWorker, NotificationRetentionWorker,
    { provide: DeviceBindingService, inject: [PrismaService, AccountAccessService],
      useFactory: (db: PrismaService, access: AccountAccessService) => new DeviceBindingService(db, access) }],
  exports: [NotificationService, NotificationDigestScheduler, NotificationDigestWorker, DeviceBindingService],
})
export class NotificationModule {}
