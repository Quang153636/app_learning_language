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
import {
  PracticeHistoryService,
  type PracticeHistoryPage,
} from './practice-history.service';
import { StudyError } from './study.error';

@Controller('environments/:environmentId/practice-history')
export class PracticeHistoryController {
  constructor(private readonly history: PracticeHistoryService) {}

  @Get()
  @UseGuards(AuthSessionGuard)
  async read(
    @Req() request: AuthenticatedRequest,
    @Param('environmentId', new ParseUUIDPipe()) environmentId: string,
    @Headers('x-environment-context-version') version: string | undefined,
    @Query() query: Record<string, string | undefined>,
  ): Promise<PracticeHistoryPage> {
    if (!version || !/^[1-9][0-9]{0,18}$/u.test(version))
      throw new AuthHttpError('CONTEXT_VERSION_REQUIRED', 400);
    if (
      Object.keys(query).some(
        (key) =>
          !['cursor', 'limit', 'fromDayOrdinal', 'toDayOrdinal'].includes(key),
      ) ||
      Object.values(query).some((value) => typeof value !== 'string') ||
      (query.limit && !/^[1-9][0-9]{0,2}$/u.test(query.limit)) ||
      (query.fromDayOrdinal &&
        !/^[1-9][0-9]{0,18}$/u.test(query.fromDayOrdinal)) ||
      (query.toDayOrdinal && !/^[1-9][0-9]{0,18}$/u.test(query.toDayOrdinal))
    )
      throw new AuthHttpError('HISTORY_QUERY_INVALID', 400);
    try {
      return await this.history.read(
        request.authContext.actor,
        environmentId,
        BigInt(version),
        {
          cursor: query.cursor,
          limit: query.limit ? Number(query.limit) : undefined,
          fromDayOrdinal: query.fromDayOrdinal
            ? BigInt(query.fromDayOrdinal)
            : undefined,
          toDayOrdinal: query.toDayOrdinal
            ? BigInt(query.toDayOrdinal)
            : undefined,
        },
      );
    } catch (error) {
      if (error instanceof AccountAccessError)
        throw new AuthHttpError('UNAUTHENTICATED', 401);
      if (error instanceof EnvironmentError)
        throw new AuthHttpError('CONTEXT_INVALIDATED', 409);
      if (error instanceof StudyError) throw new AuthHttpError(error.code, 400);
      throw error;
    }
  }
}
