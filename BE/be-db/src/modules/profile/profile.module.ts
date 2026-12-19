import { Module } from '@nestjs/common';
import { PersistenceModule } from '../../platform/persistence/persistence.module';
import { IdentityAccessModule } from '../identity-access/identity-access.module';
import { LearningEnvironmentModule } from '../learning-environment/learning-environment.module';
import { ProgressModule } from '../progress/progress.module';
import { LibraryModule } from '../library/library.module';
import { AgeDeclarationController, PrivateProfileController, ProfileNameRevisionController } from './profile.controller';
import { ProfileService } from './profile.service';

@Module({
  imports: [PersistenceModule, IdentityAccessModule, LearningEnvironmentModule, ProgressModule, LibraryModule],
  controllers: [PrivateProfileController, ProfileNameRevisionController, AgeDeclarationController],
  providers: [ProfileService],
  exports: [ProfileService],
})
export class ProfileModule {}
