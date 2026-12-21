import { Module } from '@nestjs/common';
import { APP_CONFIG } from '../../platform/config/config.module';
import type { AppConfig } from '../../platform/config/app-config';
import { PersistenceModule } from '../../platform/persistence/persistence.module';
import { LearningEnvironmentModule } from '../learning-environment/learning-environment.module';
import { VocabularyReadService } from './vocabulary-read.service';
import {
  FixtureVocabularyGenerationAdapter,
  VOCABULARY_GENERATION_PORT,
} from './generation.port';
import { CameraModule } from '../camera/camera.module';
import { IdentityAccessModule } from '../identity-access/identity-access.module';
import { LibrarySaveModule } from '../library/library-save.module';
import { VocabularyService } from './vocabulary.service';
import { VocabularyWorker } from './vocabulary.worker';
import {
  PronunciationController,
  PronunciationRequestController,
  VocabularyCreateController,
  VocabularyDraftController,
  VocabularyItemController,
} from './vocabulary.controller';
import { VocabularyItemService } from './vocabulary-item.service';
import { ProgressModule } from '../progress/progress.module';
import { StudyModule } from '../study/study.module';
import { LocalAudioStore } from './local-audio.store';
import { PronunciationService } from './pronunciation.service';
import { PronunciationWorker } from './pronunciation.worker';
import { FixtureTtsAdapter, TTS_PORT } from './tts.port';
import { loadD9A1AudioFixtures } from './d9a1-audio-fixtures';
import { loadD7Fixtures } from '../camera/d7-fixtures';
import {
  validateVocabularyContent,
  type VocabularyContent,
} from './domain/vocabulary-content';
import type { LearningLanguage } from '../learning-environment/environment.service';

@Module({
  imports: [
    PersistenceModule,
    LearningEnvironmentModule,
    CameraModule,
    IdentityAccessModule,
    LibrarySaveModule,
    ProgressModule,
    StudyModule,
  ],
  controllers: [
    VocabularyCreateController,
    VocabularyDraftController,
    VocabularyItemController,
    PronunciationController,
    PronunciationRequestController,
  ],
  providers: [
    VocabularyReadService,
    VocabularyService,
    VocabularyItemService,
    VocabularyWorker,
    PronunciationService,
    PronunciationWorker,
    LocalAudioStore,
    {
      provide: TTS_PORT,
      inject: [APP_CONFIG],
      useFactory: async (config: AppConfig) => {
        if (
          config.environment !== 'development' &&
          config.environment !== 'test'
        )
          throw new Error('TTS_FIXTURE_DISABLED');
        return new FixtureTtsAdapter(config.d9a1LocalTtsFixtureManifest
          ? await loadD9A1AudioFixtures(config.d9a1LocalTtsFixtureManifest)
          : undefined);
      },
    },
    {
      provide: VOCABULARY_GENERATION_PORT,
      inject: [APP_CONFIG],
      useFactory: async (config: AppConfig) => {
        if (
          config.environment !== 'development' &&
          config.environment !== 'test'
        )
          throw new Error('GENERATION_FIXTURE_DISABLED');
        const content = new Map<string, VocabularyContent>();
        if (config.d7LocalAiFixtureManifest) {
          for (const [key, raw] of (
            await loadD7Fixtures(config.d7LocalAiFixtureManifest)
          ).vocabulary) {
            const language = key.split(':', 1)[0] as LearningLanguage;
            if (
              validateVocabularyContent(language, raw as VocabularyContent)
                .length
            )
              throw new Error('D7_FIXTURE_VOCABULARY_INVALID');
            content.set(key, raw as VocabularyContent);
          }
        }
        return new FixtureVocabularyGenerationAdapter(content);
      },
    },
  ],
  exports: [
    VocabularyReadService,
    VocabularyItemService,
    VOCABULARY_GENERATION_PORT,
  ],
})
export class VocabularyModule {}
