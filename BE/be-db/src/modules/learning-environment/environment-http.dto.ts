import type { LearningLanguage } from './environment.service';
import type { ProgressOverview } from '../progress/progress-overview.service';

export interface EnvironmentSummaryResponse {
  id: string;
  version: number;
  environmentEtag: string;
  language: LearningLanguage;
  active: boolean;
  currentGoal: number;
  pendingGoal: number | null;
  pendingFromOrdinal: string | null;
  goalVersion: number;
  goalEtag: string;
  progress?: ProgressOverview;
}

export interface ActiveEnvironmentResponse {
  environmentId: string;
  contextVersion: string;
}
