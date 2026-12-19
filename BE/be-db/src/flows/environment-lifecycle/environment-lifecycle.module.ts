import { Module } from '@nestjs/common';
import { PersistenceModule } from '../../platform/persistence/persistence.module';
import { IdentityAccessModule } from '../../modules/identity-access/identity-access.module';
import { LearningEnvironmentModule } from '../../modules/learning-environment/learning-environment.module';
import { ProgressModule } from '../../modules/progress/progress.module';
import { CreateEnvironmentFlow } from './create-environment.flow';
import { EnvironmentController } from './environment.controller';
import { DeleteEnvironmentFlow, ENVIRONMENT_DELETE_CLOCK } from './delete-environment.flow';
import { EnvironmentDeletionMediaWorker } from './environment-deletion-media.worker';
import { CameraModule } from '../../modules/camera/camera.module';
import { VocabularyModule } from '../../modules/vocabulary/vocabulary.module';
import { LibraryModule } from '../../modules/library/library.module';
import { StudyModule } from '../../modules/study/study.module';
import { CommunityModule } from '../../modules/community/community.module';
import { ModerationModule } from '../../modules/moderation/moderation.module';
import { NotificationModule } from '../../modules/notifications/notification.module';

@Module({
  imports: [
    PersistenceModule,
    IdentityAccessModule,
    LearningEnvironmentModule,
    ProgressModule,
    CameraModule,
    VocabularyModule,
    LibraryModule,
    StudyModule,
    CommunityModule,
    ModerationModule,
    NotificationModule,
  ],
  providers: [CreateEnvironmentFlow, DeleteEnvironmentFlow, EnvironmentDeletionMediaWorker,
    { provide: ENVIRONMENT_DELETE_CLOCK, useValue: () => new Date() }],
  controllers: [EnvironmentController],
  exports: [CreateEnvironmentFlow, DeleteEnvironmentFlow, EnvironmentDeletionMediaWorker],
})
export class EnvironmentLifecycleModule {}
