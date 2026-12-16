import { Module } from '@nestjs/common';
import { PersistenceModule } from '../../platform/persistence/persistence.module';
import { IdentityAccessModule } from '../identity-access/identity-access.module';
import { EnvironmentService } from './environment.service';

@Module({
  imports: [PersistenceModule, IdentityAccessModule],
  providers: [EnvironmentService],
  exports: [EnvironmentService],
})
export class LearningEnvironmentModule {}
