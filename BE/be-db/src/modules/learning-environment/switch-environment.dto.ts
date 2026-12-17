import { IsUUID, Matches } from 'class-validator';

export class SwitchEnvironmentBody {
  @IsUUID() environmentId!: string;
  @Matches(/^(0|[1-9][0-9]{0,18})$/u) expectedContextVersion!: string;
}
