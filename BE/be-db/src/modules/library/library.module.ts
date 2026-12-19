import { Module } from '@nestjs/common';
import { PersistenceModule } from '../../platform/persistence/persistence.module';
import { LearningEnvironmentModule } from '../learning-environment/learning-environment.module';
import { VocabularyModule } from '../vocabulary/vocabulary.module';
import { LibraryService } from './library.service';
import { IdentityAccessModule } from '../identity-access/identity-access.module';
import { ProgressModule } from '../progress/progress.module';
import { StudyModule } from '../study/study.module';
import {
  CollectionController,
  CollectionMembershipController,
  CollectionMutationController,
  VocabularyBrowseController,
} from './collection.controller';

@Module({
  imports: [
    PersistenceModule,
    LearningEnvironmentModule,
    VocabularyModule,
    IdentityAccessModule,
    ProgressModule,
    StudyModule,
  ],
  providers: [LibraryService],
  controllers: [
    CollectionController,
    CollectionMutationController,
    CollectionMembershipController,
    VocabularyBrowseController,
  ],
  exports: [LibraryService],
})
export class LibraryModule {}
