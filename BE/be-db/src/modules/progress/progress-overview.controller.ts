import {
  Controller,
  Get,
  Headers,
  Param,
  ParseUUIDPipe,
  Req,
  UseGuards,
} from '@nestjs/common';
import {
  AuthSessionGuard,
  type AuthenticatedRequest,
} from '../identity-access/auth-session.guard';
import { AuthHttpError } from '../identity-access/auth-http.error';
import { AccountAccessError } from '../identity-access/account-access.error';
import { EnvironmentError } from '../learning-environment/environment.error';
import { ProgressError } from './progress.error';
import {
  ProgressOverviewService,
  type ProgressOverview,
} from './progress-overview.service';

@Controller('environments/:environmentId/progress/overview')
export class ProgressOverviewController {
  constructor(private readonly overview: ProgressOverviewService) {}

  @Get()
  @UseGuards(AuthSessionGuard)
  async get(
    @Req() request: AuthenticatedRequest,
    @Param('environmentId', new ParseUUIDPipe()) environmentId: string,
    @Headers('x-environment-context-version') version: string | undefined,
  ): Promise<ProgressOverview> {
    if (!version || !/^[1-9][0-9]{0,18}$/u.test(version))
      throw new AuthHttpError('CONTEXT_VERSION_REQUIRED', 400);
    try {
      return await this.overview.activeOverview(
        request.authContext.actor,
        environmentId,
        BigInt(version),
      );
    } catch (error) {
      if (error instanceof AccountAccessError)
        throw new AuthHttpError('UNAUTHENTICATED', 401);
      if (error instanceof EnvironmentError)
        throw new AuthHttpError('CONTEXT_INVALIDATED', 409);
      if (error instanceof ProgressError)
        throw new AuthHttpError(
          error.code,
          error.code === 'QUERY_TOO_BROAD' ? 422 : 400,
        );
      throw error;
    }
  }
}
