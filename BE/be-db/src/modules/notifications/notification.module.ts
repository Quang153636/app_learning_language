import { Module } from '@nestjs/common';
import { PersistenceModule } from '../../platform/persistence/persistence.module';
import { IdentityAccessModule } from '../identity-access/identity-access.module';
import { NotificationPreferenceController } from './notification-preference.controller';
import { NotificationService } from './notification.service';
import { LearningEnvironmentModule } from '../learning-environment/learning-environment.module';
import { ProgressModule } from '../progress/progress.module';
import { NotificationDigestScheduler } from './notification-digest.scheduler';
import { NotificationDigestWorker } from './notification-digest.worker';

@Module({
  imports: [PersistenceModule, IdentityAccessModule, LearningEnvironmentModule, ProgressModule],
  controllers: [NotificationPreferenceController],
  providers: [NotificationService, NotificationDigestScheduler, NotificationDigestWorker],
  exports: [NotificationService, NotificationDigestScheduler, NotificationDigestWorker],
})
export class NotificationModule {}
