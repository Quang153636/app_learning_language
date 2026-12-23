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
import { IsIn, IsOptional, IsString, MaxLength } from 'class-validator';
import {
  AuthSessionGuard,
  type AuthenticatedRequest,
} from '../identity-access/auth-session.guard';
import { AuthHttpError } from '../identity-access/auth-http.error';
import { AccountAccessError } from '../identity-access/account-access.error';
import { EnvironmentService } from '../learning-environment/environment.service';
import { EnvironmentError } from '../learning-environment/environment.error';
import { CommunityFeedService } from './community-feed.service';
import { CommunityError } from './community.error';

class PageQuery {
  @IsOptional() @IsString() @MaxLength(2048) cursor?: string;
}
class FeedQuery extends PageQuery {
  @IsOptional() @IsIn(['NEWEST', 'POPULAR']) sort?: 'NEWEST' | 'POPULAR';
  @IsOptional() @IsIn(['true', 'false']) hasImage?: string;
  @IsOptional() @IsIn(['true', 'false']) bookmarkedByMe?: string;
}
function context(value: string | undefined): bigint {
  if (!value || !/^[1-9][0-9]{0,18}$/u.test(value))
    throw new AuthHttpError('CONTEXT_REQUIRED', 428);
  return BigInt(value);
}
function map(error: unknown): never {
  if (error instanceof AccountAccessError)
    throw new AuthHttpError('UNAUTHENTICATED', 401);
  if (error instanceof EnvironmentError)
    throw new AuthHttpError('CONTEXT_INVALIDATED', 409);
  if (error instanceof CommunityError)
    throw new AuthHttpError(
      error.code,
      error.code === 'COMMUNITY_INELIGIBLE'
        ? 403
        : error.code === 'TARGET_UNAVAILABLE'
          ? 404
          : error.code === 'CONTEXT_INVALIDATED'
            ? 409
            : 400,
    );
  throw error;
}
// Not registered in CommunityModule: policy/B8 runtime gates remain closed.
@Controller('environments/:environmentId/community/feed')
@UseGuards(AuthSessionGuard)
export class CommunityFeedController {
  constructor(private readonly feed: CommunityFeedService) {}
  @Get() async list(
    @Req() request: AuthenticatedRequest,
    @Param('environmentId', new ParseUUIDPipe()) environmentId: string,
    @Headers('x-environment-context-version') version: string | undefined,
    @Query() query: FeedQuery,
  ) {
    try {
      return await this.feed.list(
        request.authContext.actor,
        environmentId,
        context(version),
        {
          sort: query.sort,
          cursor: query.cursor,
          hasImage:
            query.hasImage === undefined
              ? undefined
              : query.hasImage === 'true',
          bookmarkedByMe:
            query.bookmarkedByMe === undefined
              ? undefined
              : query.bookmarkedByMe === 'true',
        },
      );
    } catch (error) {
      map(error);
    }
  }
}
@Controller('community/posts')
@UseGuards(AuthSessionGuard)
export class CommunityPostReadController {
  constructor(
    private readonly feed: CommunityFeedService,
    private readonly environments: EnvironmentService,
  ) {}
  private async active(request: AuthenticatedRequest) {
    const active = (
      await this.environments.listOwned(request.authContext.actor)
    ).find((row) => row.active);
    if (!active) throw new AuthHttpError('CONTEXT_INVALIDATED', 409);
    return active.id;
  }
  @Get(':postId') async detail(
    @Req() request: AuthenticatedRequest,
    @Param('postId') postId: string,
    @Headers('x-environment-context-version') version: string | undefined,
  ) {
    try {
      const result = await this.feed.detail(
        request.authContext.actor,
        await this.active(request),
        context(version),
        postId,
      );
      if (!result) throw new AuthHttpError('TARGET_UNAVAILABLE', 404);
      return result;
    } catch (error) {
      map(error);
    }
  }
  @Get(':postId/comments') async comments(
    @Req() request: AuthenticatedRequest,
    @Param('postId') postId: string,
    @Headers('x-environment-context-version') version: string | undefined,
    @Query() query: PageQuery,
  ) {
    try {
      const environmentId = await this.active(request);
      const generation = context(version);
      const target = await this.feed.detail(
        request.authContext.actor,
        environmentId,
        generation,
        postId,
      );
      if (!target || !('title' in target))
        throw new AuthHttpError('TARGET_UNAVAILABLE', 404);
      return await this.feed.comments(
        request.authContext.actor,
        environmentId,
        generation,
        postId,
        query.cursor,
      );
    } catch (error) {
      map(error);
    }
  }
}
