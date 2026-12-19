import { Type } from 'class-transformer';
import { ArrayMaxSize, Equals, IsArray, IsBoolean, IsDefined, IsIn, IsInt, IsOptional, IsString, IsUUID, MaxLength, Min, ValidateNested } from 'class-validator';

export class DeleteVocabularyConfirmationBody {
  @IsBoolean() @Equals(true) confirmDeletion!: boolean;
}

export class EditDraftBody {
  @IsInt() @Min(1) expectedVersion!: number;
  @IsOptional() @IsString() @MaxLength(200) term?: string;
  @IsOptional() @IsString() @MaxLength(1000) meaningVi?: string;
  @IsOptional() @IsString() @MaxLength(1000) exampleTarget?: string;
  @IsOptional() @IsString() @MaxLength(1000) exampleVi?: string;
  @IsOptional() @IsString() @MaxLength(200) readingText?: string;
  @IsOptional() @IsIn(['IPA','PINYIN','KANA','HANGUL_AID']) readingKind?: 'IPA' | 'PINYIN' | 'KANA' | 'HANGUL_AID';
}
export class RegenerateDraftBody {
  @IsInt() @Min(1) expectedVersion!: number;
  @IsString() @MaxLength(500) reason!: string;
}
export class ReviewedCandidateBody {
  @IsUUID() id!: string;
  @IsInt() @Min(1) version!: number;
}
export class DuplicateReviewBody {
  @IsIn(['CREATE_NEW','DISTINCT_SENSE','USE_EXISTING']) decision!: 'CREATE_NEW' | 'DISTINCT_SENSE' | 'USE_EXISTING';
  @IsArray() @ArrayMaxSize(50) @ValidateNested({ each: true }) @Type(() => ReviewedCandidateBody) reviewedCandidates!: ReviewedCandidateBody[];
  @IsOptional() @IsUUID() existingItemId?: string;
}
export class SaveDraftBody {
  @IsInt() @Min(1) expectedVersion!: number;
  @IsUUID() sourceRequestId!: string;
  @IsUUID() sourceCandidateId!: string;
  @IsDefined() @ValidateNested() @Type(() => DuplicateReviewBody) duplicateReview!: DuplicateReviewBody;
  @IsArray() @ArrayMaxSize(50) @IsUUID(undefined, { each: true }) collectionIds: string[] = [];
}

export class EditSavedVocabularyBody {
  @IsOptional() @IsString() @MaxLength(200) term?: string;
  @IsOptional() @IsString() @MaxLength(1000) meaningVi?: string;
  @IsOptional() @IsString() @MaxLength(1000) exampleTarget?: string;
  @IsOptional() @IsString() @MaxLength(1000) exampleVi?: string;
  @IsOptional() @IsString() @MaxLength(200) readingText?: string;
  @IsOptional() @IsIn(['IPA','PINYIN','KANA','HANGUL_AID']) readingKind?: 'IPA' | 'PINYIN' | 'KANA' | 'HANGUL_AID';
  @IsOptional() @ValidateNested() @Type(() => DuplicateReviewBody) duplicateReview?: DuplicateReviewBody;
}

export class PronunciationReferenceDto {
  @IsOptional() @IsUUID() draftId?: string;
  @IsOptional() @IsUUID() itemId?: string;
  @Type(() => Number) @IsInt() @Min(1) contentVersion!: number;
}
