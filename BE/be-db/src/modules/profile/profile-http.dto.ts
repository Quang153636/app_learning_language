import { IsIn, IsString, MaxLength } from 'class-validator';

export class NameRevisionBody {
  @IsString() @MaxLength(240) name!: string;
}
export class AgeDeclarationBody {
  @IsIn(['UNDER_18', 'DECLARED_ADULT']) declaration!: 'UNDER_18' | 'DECLARED_ADULT';
}
