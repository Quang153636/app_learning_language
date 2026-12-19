import { Module } from '@nestjs/common';
import { APP_CONFIG } from '../../platform/config/config.module';
import type { AppConfig } from '../../platform/config/app-config';
import { PersistenceModule } from '../../platform/persistence/persistence.module';
import { LearningEnvironmentModule } from '../learning-environment/learning-environment.module';
import { VocabularyReadService } from './vocabulary-read.service';
import { FixtureVocabularyGenerationAdapter, VOCABULARY_GENERATION_PORT } from './generation.port';
import { CameraModule } from '../camera/camera.module';
import { IdentityAccessModule } from '../identity-access/identity-access.module';
import { LibrarySaveModule } from '../library/library-save.module';
import { VocabularyService } from './vocabulary.service';
import { VocabularyWorker } from './vocabulary.worker';
import { VocabularyCreateController, VocabularyDraftController } from './vocabulary.controller';

@Module({
  imports: [PersistenceModule, LearningEnvironmentModule, CameraModule, IdentityAccessModule, LibrarySaveModule],
  controllers: [VocabularyCreateController, VocabularyDraftController],
  providers: [VocabularyReadService, VocabularyService, VocabularyWorker, { provide: VOCABULARY_GENERATION_PORT, inject: [APP_CONFIG], useFactory: (config: AppConfig) => {
    if (config.environment !== 'development' && config.environment !== 'test') throw new Error('GENERATION_FIXTURE_DISABLED');
    return new FixtureVocabularyGenerationAdapter();
  } }],
  exports: [VocabularyReadService, VOCABULARY_GENERATION_PORT],
})
export class VocabularyModule {}
