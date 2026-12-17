import { Module } from '@nestjs/common';
import { PersistenceModule } from '../../platform/persistence/persistence.module';
import { IdentityAccessModule } from '../../modules/identity-access/identity-access.module';
import { LearningEnvironmentModule } from '../../modules/learning-environment/learning-environment.module';
import { ProgressModule } from '../../modules/progress/progress.module';
import { CreateEnvironmentFlow } from './create-environment.flow';
import { EnvironmentController } from './environment.controller';

@Module({
  imports: [
    PersistenceModule,
    IdentityAccessModule,
    LearningEnvironmentModule,
    ProgressModule,
  ],
  providers: [CreateEnvironmentFlow],
  controllers: [EnvironmentController],
  exports: [CreateEnvironmentFlow],
})
export class EnvironmentLifecycleModule {}
