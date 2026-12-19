import { Type } from 'class-transformer';
import {
  ArrayMaxSize,
  ArrayMinSize,
  Equals,
  IsArray,
  IsBoolean,
  IsInt,
  IsString,
  IsUUID,
  Min,
  ValidateNested,
} from 'class-validator';

export class DeleteCollectionConfirmationBody {
  @IsBoolean() @Equals(true) confirmDeletion!: boolean;
}

export class CreateCollectionBody {
  @IsString() name!: string;
}

export class RenameCollectionBody {
  @IsString() name!: string;
}

export class MembershipPairBody {
  @IsUUID() collectionId!: string;
  @IsUUID() itemId!: string;
  @IsInt() @Min(1) expectedVersion!: number;
}

export class AddMembershipsBody {
  @IsArray()
  @ArrayMinSize(1)
  @ArrayMaxSize(50)
  @ValidateNested({ each: true })
  @Type(() => MembershipPairBody)
  pairs!: MembershipPairBody[];
}

export interface CollectionResponse {
  id: string;
  name: string;
  version: number;
  itemCount: number;
}

export interface CollectionPageResponse {
  items: CollectionResponse[];
  nextCursor: string | null;
  hasMore: boolean;
}

export interface VocabularyResponse {
  id: string;
  environmentId: string;
  term: string | null;
  readingText: string | null;
  readingKind: string | null;
  meaningVi: string | null;
  exampleTarget: string | null;
  exampleVi: string | null;
  savedAt: string;
  contentVersion: number;
  materialVersion: number;
  status: 'NOT_STUDIED' | 'LEARNING' | 'NEEDS_REVIEW' | 'MASTERED';
  reviewDue: boolean;
}

export interface VocabularyPageResponse {
  items: VocabularyResponse[];
  nextCursor: string | null;
  hasMore: boolean;
}
