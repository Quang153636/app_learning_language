import { Module } from '@nestjs/common';
import { APP_CONFIG } from '../../platform/config/config.module';
import type { AppConfig } from '../../platform/config/app-config';
import { PersistenceModule } from '../../platform/persistence/persistence.module';
import { IdentityAccessModule } from '../identity-access/identity-access.module';
import { LearningEnvironmentModule } from '../learning-environment/learning-environment.module';
import { CameraMediaStore } from './camera-media.store';
import { CameraService } from './camera.service';
import { CameraWorker } from './camera.worker';
import { CameraController, CameraRequestController } from './camera.controller';
import {
  FixtureObjectDetectionAdapter,
  OBJECT_DETECTION_PORT,
} from './ai-ports';
import { CAMERA_CLOCK } from './camera.tokens';
import { loadD7Fixtures } from './d7-fixtures';

@Module({
  imports: [PersistenceModule, IdentityAccessModule, LearningEnvironmentModule],
  providers: [
    CameraMediaStore,
    CameraService,
    CameraWorker,
    { provide: CAMERA_CLOCK, useValue: () => new Date() },
    {
      provide: OBJECT_DETECTION_PORT,
      inject: [APP_CONFIG],
      useFactory: async (config: AppConfig) => {
        if (
          config.environment !== 'development' &&
          config.environment !== 'test'
        )
          throw new Error('CAMERA_FIXTURE_DISABLED');
        const fixtures = config.d7LocalAiFixtureManifest
          ? (await loadD7Fixtures(config.d7LocalAiFixtureManifest)).detection
          : new Map();
        return new FixtureObjectDetectionAdapter(fixtures);
      },
    },
  ],
  controllers: [CameraController, CameraRequestController],
  exports: [CameraService, OBJECT_DETECTION_PORT],
})
export class CameraModule {}
