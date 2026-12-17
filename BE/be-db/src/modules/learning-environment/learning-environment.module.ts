import { Module } from '@nestjs/common';
import { PersistenceModule } from '../../platform/persistence/persistence.module';
import { IdentityAccessModule } from '../identity-access/identity-access.module';
import { EnvironmentService } from './environment.service';
import {
  ActiveEnvironmentController,
  OwnedEnvironmentController,
} from './environment.controller';

@Module({
  imports: [PersistenceModule, IdentityAccessModule],
  providers: [EnvironmentService],
  controllers: [OwnedEnvironmentController, ActiveEnvironmentController],
  exports: [EnvironmentService],
})
export class LearningEnvironmentModule {}
