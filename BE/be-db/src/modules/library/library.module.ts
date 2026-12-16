import { Module } from '@nestjs/common';
import { PersistenceModule } from '../../platform/persistence/persistence.module';
import { LearningEnvironmentModule } from '../learning-environment/learning-environment.module';
import { VocabularyModule } from '../vocabulary/vocabulary.module';
import { LibraryService } from './library.service';

@Module({
  imports: [PersistenceModule, LearningEnvironmentModule, VocabularyModule],
  providers: [LibraryService],
  exports: [LibraryService],
})
export class LibraryModule {}
