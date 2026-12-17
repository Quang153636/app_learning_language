import {
  Body,
  Controller,
  Headers,
  HttpCode,
  Post,
  Req,
  UseGuards,
} from '@nestjs/common';
import { IsIn, IsInt, IsOptional, IsString } from 'class-validator';
import {
  AuthSessionGuard,
  type AuthenticatedRequest,
} from '../../modules/identity-access/auth-session.guard';
import { AuthHttpError } from '../../modules/identity-access/auth-http.error';
import { EnvironmentError } from '../../modules/learning-environment/environment.error';
import { AccountAccessError } from '../../modules/identity-access/account-access.error';
import { CreateEnvironmentFlow } from './create-environment.flow';
import type { LearningLanguage } from '../../modules/learning-environment/environment.service';
import type { DailyGoal } from '../../modules/progress/goal.service';
import type { CreateEnvironmentResponse } from './environment-http.dto';

class CreateEnvironmentBody {
  @IsIn(['EN', 'ZH', 'JA', 'KO']) language!: LearningLanguage;
  @IsInt() @IsIn([5, 10, 20]) goal!: DailyGoal;
  @IsOptional() @IsString() confirmedLearningZone?: string;
}

@Controller('me/environments')
export class EnvironmentController {
  constructor(private readonly flow: CreateEnvironmentFlow) {}

  @Post()
  @UseGuards(AuthSessionGuard)
  @HttpCode(201)
  async create(
    @Req() request: AuthenticatedRequest,
    @Headers('idempotency-key') requestKey: string | undefined,
    @Body() body: CreateEnvironmentBody,
  ): Promise<CreateEnvironmentResponse> {
    try {
      const created = await this.flow.create(request.authContext.actor, {
        language: body.language,
        goal: body.goal,
        confirmedLearningZone: body.confirmedLearningZone,
        requestKey: requestKey ?? '',
      });
      return {
        id: created.id,
        language: created.language,
        active: created.active,
        currentGoal: created.currentGoal,
        pendingGoal: created.pendingGoal ?? null,
        pendingFromOrdinal: created.pendingFromOrdinal ?? null,
        goalVersion: created.goalVersion,
        goalEtag: `"goal-${created.goalVersion}"`,
      };
    } catch (error) {
      if (error instanceof AccountAccessError)
        throw new AuthHttpError('UNAUTHENTICATED', 401);
      if (error instanceof EnvironmentError) {
        const conflict = [
          'ENVIRONMENT_EXISTS',
          'IDEMPOTENCY_KEY_REUSE',
          'RECEIPT_EXPIRED',
        ].includes(error.code);
        throw new AuthHttpError(error.code, conflict ? 409 : 400);
      }
      throw error;
    }
  }
}
