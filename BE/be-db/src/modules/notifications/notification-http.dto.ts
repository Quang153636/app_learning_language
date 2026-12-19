import { IsBoolean, IsOptional } from 'class-validator';

export class NotificationPreferencePatchBody {
  @IsOptional() @IsBoolean() learningEnabled?: boolean;
  @IsOptional() @IsBoolean() communityEnabled?: boolean;
}
