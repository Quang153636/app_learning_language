import { Module } from '@nestjs/common';
import { AppConfigModule } from './platform/config/config.module';
import { PersistenceModule } from './platform/persistence/persistence.module';
import { HealthModule } from './platform/health/health.module';
import { EnvironmentLifecycleModule } from './flows/environment-lifecycle/environment-lifecycle.module';
import { LibraryModule } from './modules/library/library.module';
import { IdentityAccessModule } from './modules/identity-access/identity-access.module';
import { StudyModule } from './modules/study/study.module';
import { CameraModule } from './modules/camera/camera.module';
import { ProfileModule } from './modules/profile/profile.module';
import { CommunityModule } from './modules/community/community.module';
import { ModerationModule } from './modules/moderation/moderation.module';
import { NotificationModule } from './modules/notifications/notification.module';
import { CommunityDeletionModule } from './flows/community-deletion/community-deletion.module';
import { AccountDeletionModule } from './flows/account-deletion/account-deletion.module';

@Module({
  imports: [
    AppConfigModule,
    PersistenceModule,
    HealthModule,
    EnvironmentLifecycleModule,
    LibraryModule,
    IdentityAccessModule,
    StudyModule,
    CameraModule,
    ProfileModule,
    CommunityModule,
    ModerationModule,
    NotificationModule,
    CommunityDeletionModule,
    AccountDeletionModule,
  ],
})
export class AppModule {}
