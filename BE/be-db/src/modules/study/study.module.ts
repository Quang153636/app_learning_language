import { Module } from '@nestjs/common';
import { PersistenceModule } from '../../platform/persistence/persistence.module';
import { LearningEnvironmentModule } from '../learning-environment/learning-environment.module';
import { IdentityAccessModule } from '../identity-access/identity-access.module';
import { StudyService } from './study.service';
import { StudyController, StartStudyController } from './study.controller';
import { ProgressModule } from '../progress/progress.module';
import { PracticeHistoryService } from './practice-history.service';
import { PracticeHistoryController } from './practice-history.controller';
import { StudyAssessmentService } from './study-assessment.service';

@Module({
  imports: [
    PersistenceModule,
    LearningEnvironmentModule,
    IdentityAccessModule,
    ProgressModule,
  ],
  providers: [StudyService, StudyAssessmentService, PracticeHistoryService],
  controllers: [
    StartStudyController,
    StudyController,
    PracticeHistoryController,
  ],
  exports: [StudyService],
})
export class StudyModule {}
