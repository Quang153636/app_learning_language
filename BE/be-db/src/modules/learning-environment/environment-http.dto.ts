import type { LearningLanguage } from './environment.service';

export interface EnvironmentSummaryResponse {
  id: string;
  language: LearningLanguage;
  active: boolean;
  currentGoal: number;
  pendingGoal: number | null;
  pendingFromOrdinal: string | null;
  goalVersion: number;
  goalEtag: string;
}

export interface ActiveEnvironmentResponse {
  environmentId: string;
  contextVersion: string;
}
