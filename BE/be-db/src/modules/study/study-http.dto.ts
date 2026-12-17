import { IsIn, IsInt, IsOptional, IsUUID, Min } from 'class-validator';

export class StartStudyBody {
  @IsIn(['FLASHCARD', 'QUIZ']) mode!: 'FLASHCARD' | 'QUIZ';
  @IsIn(['ALL', 'COLLECTION']) sourceKind!: 'ALL' | 'COLLECTION';
  @IsOptional() @IsUUID() collectionId?: string;
}

export class RevealBody {
  @IsInt() @Min(1) expectedVersion!: number;
}

export class AssessFlashcardBody {
  @IsIn(['REMEMBERED', 'NOT_REMEMBERED']) rating!:
    'REMEMBERED' | 'NOT_REMEMBERED';
  @IsInt() @Min(1) expectedVersion!: number;
}

export class StudyVersionBody {
  @IsInt() @Min(1) expectedVersion!: number;
}

export interface AssessmentResponse {
  assessmentId: string;
  questionId: string;
  learningDayId: string;
  originalOrder: string;
  effectiveResult: 'POSITIVE' | 'NEGATIVE';
  version: number;
  progress: {
    distinctItemsToday: number;
    xpToday: number;
    goalCompleted: boolean;
    vocabularyStatus: string;
    nextDueOrdinal: string | null;
  };
}

export interface StudyQuestionResponse {
  id: string;
  itemId: string;
  sequence: number;
  front: string;
  revealed: boolean;
  version: number;
  back?: string;
  readingText?: string | null;
  exampleTarget?: string | null;
  exampleVi?: string | null;
}

export interface StudySessionResponse {
  id: string;
  environmentId: string;
  mode: string;
  sourceKind: string;
  sourceCollectionId: string | null;
  status: string;
  version: number;
  questions: StudyQuestionResponse[];
}
