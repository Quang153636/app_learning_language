import {
  Controller,
  Get,
  Headers,
  Param,
  ParseUUIDPipe,
  Query,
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
  ProgressStatisticsService,
  type ProgressStatistics,
  type StatisticsRange,
} from './progress-statistics.service';

@Controller('environments/:environmentId/progress/statistics')
export class ProgressStatisticsController {
  constructor(private readonly statistics: ProgressStatisticsService) {}

  @Get()
  @UseGuards(AuthSessionGuard)
  async get(
    @Req() request: AuthenticatedRequest,
    @Param('environmentId', new ParseUUIDPipe()) environmentId: string,
    @Headers('x-environment-context-version') version: string | undefined,
    @Query('range') range: StatisticsRange | undefined,
    @Query() query: Record<string, string | undefined>,
  ): Promise<ProgressStatistics> {
    if (
      Object.keys(query).some((key) => key !== 'range') ||
      Object.values(query).some((value) => typeof value !== 'string')
    )
      throw new AuthHttpError('RANGE_INVALID', 400);
    if (!version || !/^[1-9][0-9]{0,18}$/u.test(version))
      throw new AuthHttpError('CONTEXT_VERSION_REQUIRED', 400);
    if (range !== undefined && !['day', 'week', 'overall'].includes(range))
      throw new AuthHttpError('RANGE_INVALID', 400);
    try {
      return await this.statistics.read(
        request.authContext.actor,
        environmentId,
        BigInt(version),
        range ?? 'day',
      );
    } catch (error) {
      if (error instanceof AccountAccessError)
        throw new AuthHttpError('UNAUTHENTICATED', 401);
      if (error instanceof EnvironmentError)
        throw new AuthHttpError('CONTEXT_INVALIDATED', 409);
      if (error instanceof ProgressError)
        throw new AuthHttpError(error.code, 400);
      throw error;
    }
  }
}
