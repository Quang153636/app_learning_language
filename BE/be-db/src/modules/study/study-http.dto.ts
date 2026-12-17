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
  @IsOptional() @IsIn(['REMEMBERED', 'NOT_REMEMBERED']) rating?:
    'REMEMBERED' | 'NOT_REMEMBERED';
  @IsOptional() @IsUUID() optionId?: string;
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
  selectedOptionId?: string;
  correctOptionId?: string;
  correctAnswer?: string;
  isCorrect?: boolean;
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
  itemId?: string;
  sequence: number;
  front: string;
  revealed: boolean;
  version: number;
  status: string;
  direction?: 'TERM_TO_MEANING' | 'MEANING_TO_TERM';
  options?: Array<{ id: string; text: string }>;
  selectedOptionId?: string | null;
  correctOptionId?: string;
  correctAnswer?: string;
  isCorrect?: boolean;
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
