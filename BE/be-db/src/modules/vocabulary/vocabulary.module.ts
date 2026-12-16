import { Module } from '@nestjs/common';
import { PersistenceModule } from '../../platform/persistence/persistence.module';
import { LearningEnvironmentModule } from '../learning-environment/learning-environment.module';
import { VocabularyReadService } from './vocabulary-read.service';

@Module({
  imports: [PersistenceModule, LearningEnvironmentModule],
  providers: [VocabularyReadService],
  exports: [VocabularyReadService],
})
export class VocabularyModule {}
