import {
  Body,
  Controller,
  Headers,
  HttpCode,
  Param,
  ParseUUIDPipe,
  Post,
  Req,
  UseGuards,
} from '@nestjs/common';
import { Equals, IsBoolean, IsIn, IsInt, IsOptional, IsString, IsUUID, Matches } from 'class-validator';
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
import { DeleteEnvironmentFlow, type EnvironmentDeletionState } from './delete-environment.flow';

class CreateEnvironmentBody {
  @IsIn(['EN', 'ZH', 'JA', 'KO']) language!: LearningLanguage;
  @IsInt() @IsIn([5, 10, 20]) goal!: DailyGoal;
  @IsOptional() @IsString() confirmedLearningZone?: string;
}

class DeleteEnvironmentBody {
  @IsBoolean() @Equals(true) confirmDeletion!: boolean;
  @IsOptional() @IsUUID() replacementEnvironmentId?: string | null;
  @IsString() @Matches(/^[0-9a-f]{64}$/u) reauthenticationGrant!: string;
}

function contextVersion(value: string | undefined): bigint {
  if (!value || !/^[1-9][0-9]{0,18}$/u.test(value)) throw new AuthHttpError('CONTEXT_VERSION_REQUIRED', 428);
  return BigInt(value);
}

function environmentVersion(value: string | undefined): number {
  const match = /^"environment-([1-9][0-9]{0,8})"$/u.exec(value ?? '');
  if (!match) throw new AuthHttpError('VERSION_REQUIRED', 428);
  return Number(match[1]);
}

@Controller('me/environments')
export class EnvironmentController {
  constructor(private readonly flow: CreateEnvironmentFlow, private readonly deletion: DeleteEnvironmentFlow) {}

  @Post(':environmentId/deletion-confirmations')
  @UseGuards(AuthSessionGuard)
  @HttpCode(200)
  async delete(@Req() request: AuthenticatedRequest,
    @Param('environmentId', new ParseUUIDPipe()) environmentId: string,
    @Headers('idempotency-key') requestKey: string | undefined,
    @Headers('if-match') etag: string | undefined,
    @Headers('x-environment-context-version') context: string | undefined,
    @Body() body: DeleteEnvironmentBody): Promise<EnvironmentDeletionState> {
    try {
      return await this.deletion.delete(request.authContext.actor, {
        environmentId, requestKey: requestKey ?? '', expectedVersion: environmentVersion(etag),
        contextVersion: contextVersion(context), replacementEnvironmentId: body.replacementEnvironmentId ?? null,
        reauthenticationGrant: body.reauthenticationGrant,
      });
    } catch (error) {
      if (error instanceof AccountAccessError) throw new AuthHttpError('UNAUTHENTICATED', 401);
      if (error instanceof EnvironmentError) {
        const status = error.code === 'ENVIRONMENT_UNAVAILABLE' ? 404
          : ['VERSION_CONFLICT', 'CONTEXT_CONFLICT'].includes(error.code) ? 412
            : ['IDEMPOTENCY_KEY_REUSE', 'RECEIPT_EXPIRED', 'REPLACEMENT_REQUIRED'].includes(error.code) ? 409 : 400;
        throw new AuthHttpError(error.code, status);
      }
      if (error instanceof Error && error.message === 'REAUTH_INVALID') throw new AuthHttpError('REAUTH_INVALID', 403);
      throw error;
    }
  }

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
        version: created.version,
        environmentEtag: `"environment-${created.version}"`,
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
