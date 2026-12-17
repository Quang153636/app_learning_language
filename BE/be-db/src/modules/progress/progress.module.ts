import { Module } from '@nestjs/common';
import { GoalService } from './goal.service';
import {
  LearningCalendarService,
  PROGRESS_CLOCK,
} from './learning-calendar.service';
import { PersistenceModule } from '../../platform/persistence/persistence.module';
import { IdentityAccessModule } from '../identity-access/identity-access.module';
import { GoalController } from './goal.controller';

@Module({
  imports: [PersistenceModule, IdentityAccessModule],
  providers: [
    GoalService,
    { provide: PROGRESS_CLOCK, useValue: () => new Date() },
    LearningCalendarService,
  ],
  controllers: [GoalController],
  exports: [GoalService, LearningCalendarService],
})
export class ProgressModule {}
