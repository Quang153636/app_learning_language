import { Module } from '@nestjs/common';
import { AppConfigModule } from './platform/config/config.module';
import { PersistenceModule } from './platform/persistence/persistence.module';
import { HealthModule } from './platform/health/health.module';
import { EnvironmentLifecycleModule } from './flows/environment-lifecycle/environment-lifecycle.module';
import { LibraryModule } from './modules/library/library.module';
import { IdentityAccessModule } from './modules/identity-access/identity-access.module';
import { StudyModule } from './modules/study/study.module';
import { CameraModule } from './modules/camera/camera.module';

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
  ],
})
export class AppModule {}
