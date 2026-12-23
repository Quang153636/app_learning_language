// Registered only in the D11 Jest HTTP test module.
import { Controller, Delete, Headers, HttpCode, Param, Put, Req, UseGuards } from '@nestjs/common';
import { AuthSessionGuard, type AuthenticatedRequest } from '../src/modules/identity-access/auth-session.guard';
import { AuthHttpError } from '../src/modules/identity-access/auth-http.error';
import { AccountAccessError } from '../src/modules/identity-access/account-access.error';
import { EnvironmentService } from '../src/modules/learning-environment/environment.service';
import { CommunityFeedService } from '../src/modules/community/community-feed.service';
import { CommunityError } from '../src/modules/community/community.error';
import { D11WriteQuota } from './d11-write-quota';

function relationVersion(value: string | undefined): number {
  const match = /^"interaction-(0|[1-9][0-9]{0,9})"$/.exec(value ?? '');
  const number = match ? Number(match[1]) : -1;
  if (!Number.isSafeInteger(number) || number < 0 || number > 2147483647)
    throw new AuthHttpError('VERSION_REQUIRED', 428);
  return number;
}
function context(value?: string): bigint {
  if (!value || !/^[1-9][0-9]{0,18}$/.test(value)) throw new AuthHttpError('CONTEXT_REQUIRED', 428);
  return BigInt(value);
}
function map(error: unknown): never {
  if (error instanceof AccountAccessError) throw new AuthHttpError('UNAUTHENTICATED', 401);
  if (error instanceof CommunityError) throw new AuthHttpError(error.code,
    error.code === 'COMMUNITY_INELIGIBLE' ? 403 : error.code === 'VERSION_CONFLICT' ? 412 : error.code === 'CONTEXT_INVALIDATED' ? 409 : error.code === 'TARGET_UNAVAILABLE' ? 404 : 400);
  throw error;
}

@Controller('community/posts')
@UseGuards(AuthSessionGuard, D11WriteQuota)
export class D11InteractionController {
  constructor(private readonly feed: CommunityFeedService, private readonly environments: EnvironmentService) {}
  private async toggle(request: AuthenticatedRequest, postId: string, kind: 'LIKE' | 'BOOKMARK', active: boolean,
    ctx: string | undefined, relation: string | undefined) {
    try {
      const environment = (await this.environments.listOwned(request.authContext.actor)).find((row) => row.active);
      if (!environment) throw new AuthHttpError('CONTEXT_INVALIDATED', 409);
      const detail = await this.feed.detail(request.authContext.actor, environment.id, context(ctx), postId);
      if (!detail || !('acceptedRevisionId' in detail)) throw new AuthHttpError('TARGET_UNAVAILABLE', 404);
      return await this.feed.setInteraction(request.authContext.actor, environment.id, context(ctx), postId,
        detail.version, kind, relationVersion(relation), active);
    } catch (error) {
      if (error instanceof AuthHttpError) throw error;
      map(error);
    }
  }
  @Put(':postId/like')
  like(@Req() req: AuthenticatedRequest, @Param('postId') id: string,
    @Headers('x-environment-context-version') ctx: string | undefined, @Headers('if-match') match: string | undefined) {
    return this.toggle(req, id, 'LIKE', true, ctx, match);
  }
  @Delete(':postId/like') @HttpCode(204)
  async unlike(@Req() req: AuthenticatedRequest, @Param('postId') id: string,
    @Headers('x-environment-context-version') ctx: string | undefined, @Headers('if-match') match: string | undefined) {
    await this.toggle(req, id, 'LIKE', false, ctx, match);
  }
  @Put(':postId/bookmark')
  bookmark(@Req() req: AuthenticatedRequest, @Param('postId') id: string,
    @Headers('x-environment-context-version') ctx: string | undefined, @Headers('if-match') match: string | undefined) {
    return this.toggle(req, id, 'BOOKMARK', true, ctx, match);
  }
  @Delete(':postId/bookmark') @HttpCode(204)
  async unbookmark(@Req() req: AuthenticatedRequest, @Param('postId') id: string,
    @Headers('x-environment-context-version') ctx: string | undefined, @Headers('if-match') match: string | undefined) {
    await this.toggle(req, id, 'BOOKMARK', false, ctx, match);
  }
}
