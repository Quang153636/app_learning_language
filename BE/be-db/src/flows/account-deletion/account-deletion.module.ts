import { Module } from '@nestjs/common';
import { PersistenceModule } from '../../platform/persistence/persistence.module';
import { IdentityAccessModule } from '../../modules/identity-access/identity-access.module';
import { EnvironmentLifecycleModule } from '../environment-lifecycle/environment-lifecycle.module';
import { LearningEnvironmentModule } from '../../modules/learning-environment/learning-environment.module';
import { ProfileModule } from '../../modules/profile/profile.module';
import { ModerationModule } from '../../modules/moderation/moderation.module';
import { CommunityModule } from '../../modules/community/community.module';
import { NotificationModule } from '../../modules/notifications/notification.module';
import { ProgressModule } from '../../modules/progress/progress.module';
import { CameraModule } from '../../modules/camera/camera.module';
import { VocabularyModule } from '../../modules/vocabulary/vocabulary.module';
import { AccountDeletionFlow, ACCOUNT_DELETION_CLOCK } from './account-deletion.flow';
import { AccountDeletionWorker } from './account-deletion.worker';

@Module({
  imports: [PersistenceModule, IdentityAccessModule, EnvironmentLifecycleModule,
    LearningEnvironmentModule, ProfileModule, ModerationModule, CommunityModule,
    NotificationModule, ProgressModule, CameraModule, VocabularyModule],
  providers: [AccountDeletionFlow, AccountDeletionWorker,
    { provide: ACCOUNT_DELETION_CLOCK, useValue: () => new Date() }],
  exports: [AccountDeletionFlow, AccountDeletionWorker],
})
export class AccountDeletionModule {}
