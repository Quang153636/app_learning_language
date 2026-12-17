import { Body, Controller, Get, Put, Req, UseGuards } from '@nestjs/common';
import {
  AuthSessionGuard,
  type AuthenticatedRequest,
} from '../identity-access/auth-session.guard';
import { AuthHttpError } from '../identity-access/auth-http.error';
import { AccountAccessError } from '../identity-access/account-access.error';
import { EnvironmentService } from './environment.service';
import { EnvironmentError } from './environment.error';
import { SwitchEnvironmentBody } from './switch-environment.dto';
import type {
  ActiveEnvironmentResponse,
  EnvironmentSummaryResponse,
} from './environment-http.dto';

@Controller('me/environments')
export class OwnedEnvironmentController {
  constructor(private readonly environments: EnvironmentService) {}

  @Get()
  @UseGuards(AuthSessionGuard)
  async list(
    @Req() request: AuthenticatedRequest,
  ): Promise<EnvironmentSummaryResponse[]> {
    const items = await this.environments.listOwned(request.authContext.actor);
    return items.map((item) => ({
      id: item.id,
      language: item.language,
      active: item.active,
      currentGoal: item.currentGoal,
      pendingGoal: item.pendingGoal ?? null,
      pendingFromOrdinal: item.pendingFromOrdinal ?? null,
      goalVersion: item.goalVersion,
      goalEtag: `"goal-${item.goalVersion}"`,
    }));
  }
}

@Controller('me/active-environment')
export class ActiveEnvironmentController {
  constructor(private readonly environments: EnvironmentService) {}

  @Put()
  @UseGuards(AuthSessionGuard)
  async switch(
    @Req() request: AuthenticatedRequest,
    @Body() body: SwitchEnvironmentBody,
  ): Promise<ActiveEnvironmentResponse> {
    try {
      const result = await this.environments.switchActive(
        request.authContext.actor,
        body.environmentId,
        BigInt(body.expectedContextVersion),
      );
      return {
        environmentId: result.environmentId,
        contextVersion: result.contextVersion.toString(),
      };
    } catch (error) {
      if (error instanceof AccountAccessError)
        throw new AuthHttpError('UNAUTHENTICATED', 401);
      if (error instanceof EnvironmentError)
        throw new AuthHttpError(
          error.code,
          error.code === 'CONTEXT_CONFLICT' ? 409 : 404,
        );
      throw error;
    }
  }
}
