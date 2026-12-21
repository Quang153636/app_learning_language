import { Module } from '@nestjs/common';
import { GoalService } from './goal.service';
import {
  LearningCalendarService,
  PROGRESS_CLOCK,
} from './learning-calendar.service';
import { PersistenceModule } from '../../platform/persistence/persistence.module';
import { IdentityAccessModule } from '../identity-access/identity-access.module';
import { GoalController } from './goal.controller';
import { PracticeProgressService } from './practice-progress.service';
import { ProgressOverviewService } from './progress-overview.service';
import { ProgressOverviewController } from './progress-overview.controller';
import { LearningEnvironmentModule } from '../learning-environment/learning-environment.module';
import { OwnedEnvironmentController } from '../learning-environment/environment.controller';
import { ProgressStatisticsService } from './progress-statistics.service';
import { ProgressStatisticsController } from './progress-statistics.controller';
import { LearningCalendarController } from './learning-calendar.controller';

@Module({
  imports: [PersistenceModule, IdentityAccessModule, LearningEnvironmentModule],
  providers: [
    GoalService,
    { provide: PROGRESS_CLOCK, useValue: () => new Date() },
    LearningCalendarService,
    PracticeProgressService,
    ProgressOverviewService,
    ProgressStatisticsService,
  ],
  controllers: [
    GoalController,
    ProgressOverviewController,
    ProgressStatisticsController,
    OwnedEnvironmentController,
    LearningCalendarController,
  ],
  exports: [GoalService, LearningCalendarService, PracticeProgressService, ProgressOverviewService],
})
export class ProgressModule {}
