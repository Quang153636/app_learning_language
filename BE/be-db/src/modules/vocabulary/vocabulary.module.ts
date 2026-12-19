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
import { PronunciationController, PronunciationRequestController, VocabularyCreateController, VocabularyDraftController, VocabularyItemController } from './vocabulary.controller';
import { VocabularyItemService } from './vocabulary-item.service';
import { ProgressModule } from '../progress/progress.module';
import { StudyModule } from '../study/study.module';
import { LocalAudioStore } from './local-audio.store';
import { PronunciationService } from './pronunciation.service';
import { PronunciationWorker } from './pronunciation.worker';
import { FixtureTtsAdapter, TTS_PORT } from './tts.port';

@Module({
  imports: [PersistenceModule, LearningEnvironmentModule, CameraModule, IdentityAccessModule, LibrarySaveModule, ProgressModule, StudyModule],
  controllers: [VocabularyCreateController, VocabularyDraftController, VocabularyItemController, PronunciationController, PronunciationRequestController],
  providers: [VocabularyReadService, VocabularyService, VocabularyItemService, VocabularyWorker, PronunciationService, PronunciationWorker, LocalAudioStore, { provide: TTS_PORT, inject: [APP_CONFIG], useFactory: (config: AppConfig) => {
    if (config.environment !== 'development' && config.environment !== 'test') throw new Error('TTS_FIXTURE_DISABLED');
    return new FixtureTtsAdapter();
  } }, { provide: VOCABULARY_GENERATION_PORT, inject: [APP_CONFIG], useFactory: (config: AppConfig) => {
    if (config.environment !== 'development' && config.environment !== 'test') throw new Error('GENERATION_FIXTURE_DISABLED');
    return new FixtureVocabularyGenerationAdapter();
  } }],
  exports: [VocabularyReadService, VocabularyItemService, VOCABULARY_GENERATION_PORT],
})
export class VocabularyModule {}
