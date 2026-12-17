import { IsIn, IsInt } from 'class-validator';
import type { DailyGoal } from './goal.service';

export class ChangeGoalBody {
  @IsInt() @IsIn([5, 10, 20]) goal!: DailyGoal;
}

export interface GoalStateResponse {
  currentGoal: DailyGoal;
  pendingGoal: DailyGoal | null;
  pendingFromOrdinal: string | null;
  version: number;
}
