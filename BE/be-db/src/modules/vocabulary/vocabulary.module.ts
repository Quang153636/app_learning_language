import { Module } from '@nestjs/common';
import { APP_CONFIG } from '../../platform/config/config.module';
import type { AppConfig } from '../../platform/config/app-config';
import { PersistenceModule } from '../../platform/persistence/persistence.module';
import { LearningEnvironmentModule } from '../learning-environment/learning-environment.module';
import { VocabularyReadService } from './vocabulary-read.service';
import { FixtureVocabularyGenerationAdapter, VOCABULARY_GENERATION_PORT } from './generation.port';

@Module({
  imports: [PersistenceModule, LearningEnvironmentModule],
  providers: [VocabularyReadService, { provide: VOCABULARY_GENERATION_PORT, inject: [APP_CONFIG], useFactory: (config: AppConfig) => {
    if (config.environment !== 'development' && config.environment !== 'test') throw new Error('GENERATION_FIXTURE_DISABLED');
    return new FixtureVocabularyGenerationAdapter();
  } }],
  exports: [VocabularyReadService, VOCABULARY_GENERATION_PORT],
})
export class VocabularyModule {}
