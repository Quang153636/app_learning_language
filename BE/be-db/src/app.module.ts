import { Module } from '@nestjs/common';
import { AppConfigModule } from './platform/config/config.module';
import { PersistenceModule } from './platform/persistence/persistence.module';
import { HealthModule } from './platform/health/health.module';
import { EnvironmentLifecycleModule } from './flows/environment-lifecycle/environment-lifecycle.module';
import { LibraryModule } from './modules/library/library.module';
import { IdentityAccessModule } from './modules/identity-access/identity-access.module';
import { StudyModule } from './modules/study/study.module';

@Module({
  imports: [
    AppConfigModule,
    PersistenceModule,
    HealthModule,
    EnvironmentLifecycleModule,
    LibraryModule,
    IdentityAccessModule,
    StudyModule,
  ],
})
export class AppModule {}
