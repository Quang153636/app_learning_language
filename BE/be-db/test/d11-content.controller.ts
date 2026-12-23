// Only the isolated D11 Nest test module registers this controller.
import { Body, Controller, Delete, Headers, HttpCode, Param, Patch, Post, Req, UseGuards } from '@nestjs/common';
import { IsBoolean, IsOptional, IsString, IsUUID, Length } from 'class-validator';
import { AuthSessionGuard, type AuthenticatedRequest } from '../src/modules/identity-access/auth-session.guard';
import { AuthHttpError } from '../src/modules/identity-access/auth-http.error';
import { AccountAccessError } from '../src/modules/identity-access/account-access.error';
import { EnvironmentService } from '../src/modules/learning-environment/environment.service';
import { CommunityContentService } from '../src/modules/community/community-content.service';
import { CommunityDeletionFlow } from '../src/flows/community-deletion/community-deletion.flow';
import { CommunityError } from '../src/modules/community/community.error';
import { D11WriteQuota } from './d11-write-quota';

class PostEdit {
  @IsString() @Length(1, 100) title!: string;
  @IsString() @Length(1, 2000) body!: string;
}
class CommentEdit {
  @IsString() @Length(1, 1000) body!: string;
}
class CommentCreate extends CommentEdit {
  @IsOptional() @IsUUID() parentCommentId?: string;
}
class PostRemoval {
  @IsBoolean() confirmed!: boolean;
}
function context(value?: string): bigint {
  if (!value || !/^[1-9][0-9]{0,18}$/.test(value)) throw new AuthHttpError('CONTEXT_REQUIRED', 428);
  return BigInt(value);
}
function version(value: string | undefined, kind: 'post' | 'comment'): number {
  const match = new RegExp('^"' + kind + '-([1-9][0-9]{0,9})"$').exec(value ?? '');
  if (!match || Number(match[1]) > 2147483647) throw new AuthHttpError('VERSION_REQUIRED', 428);
  return Number(match[1]);
}
function key(value?: string): string {
  if (!value || !/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(value))
    throw new AuthHttpError('IDEMPOTENCY_KEY_REQUIRED', 428);
  return value;
}
function map(error: unknown): never {
  if (error instanceof AuthHttpError) throw error;
  if (error instanceof AccountAccessError) throw new AuthHttpError('UNAUTHENTICATED', 401);
  if (error instanceof CommunityError) throw new AuthHttpError(error.code,
    error.code === 'COMMUNITY_INELIGIBLE' ? 403 : error.code === 'VERSION_CONFLICT' ? 412 : ['REVISION_PENDING', 'SUBMISSION_CONFLICT', 'CONTEXT_INVALIDATED'].includes(error.code) ? 409 : error.code === 'TARGET_UNAVAILABLE' ? 404 : 400);
  throw error;
}

@Controller()
@UseGuards(AuthSessionGuard, D11WriteQuota)
export class D11ContentController {
  constructor(private readonly content: CommunityContentService, private readonly environments: EnvironmentService,
    private readonly deletion: CommunityDeletionFlow) {}
  private async active(req: AuthenticatedRequest) {
    const row = (await this.environments.listOwned(req.authContext.actor)).find((entry) => entry.active);
    if (!row) throw new AuthHttpError('CONTEXT_INVALIDATED', 409);
    return row.id;
  }
  @Post('environments/:environmentId/community/posts')
  async createPost(@Req() req: AuthenticatedRequest, @Param('environmentId') environmentId: string,
    @Headers('x-environment-context-version') ctx: string | undefined,
    @Headers('idempotency-key') requestKey: string | undefined, @Body() body: PostEdit) {
    try {
      return await this.content.stagePost(req.authContext.actor, environmentId, context(ctx), body.title, body.body, key(requestKey));
    } catch (error) { map(error); }
  }
  @Post('community/posts/:postId/comments')
  async createComment(@Req() req: AuthenticatedRequest, @Param('postId') postId: string,
    @Headers('x-environment-context-version') ctx: string | undefined,
    @Headers('idempotency-key') requestKey: string | undefined, @Body() body: CommentCreate) {
    try {
      return await this.content.stageComment(req.authContext.actor, await this.active(req), context(ctx), postId,
        body.parentCommentId ?? null, body.body, key(requestKey));
    } catch (error) { map(error); }
  }
  @Patch('community/posts/:postId') @HttpCode(202)
  async editPost(@Req() req: AuthenticatedRequest, @Param('postId') id: string, @Headers('if-match') etag: string | undefined,
    @Headers('x-environment-context-version') ctx: string | undefined, @Body() body: PostEdit) {
    try {
      return await this.content.stagePostEdit(req.authContext.actor, await this.active(req), context(ctx), id,
        version(etag, 'post'), body.title, body.body);
    } catch (error) { map(error); }
  }
  @Patch('community/comments/:commentId') @HttpCode(202)
  async editComment(@Req() req: AuthenticatedRequest, @Param('commentId') id: string, @Headers('if-match') etag: string | undefined,
    @Headers('x-environment-context-version') ctx: string | undefined, @Body() body: CommentEdit) {
    try {
      return await this.content.stageCommentEdit(req.authContext.actor, await this.active(req), context(ctx), id,
        version(etag, 'comment'), body.body);
    } catch (error) { map(error); }
  }
  @Post('community/posts/:postId/deletion-confirmations') @HttpCode(204)
  async removePost(@Req() req: AuthenticatedRequest, @Param('postId') id: string,
    @Headers('if-match') etag: string | undefined,
    @Headers('x-environment-context-version') ctx: string | undefined, @Body() body: PostRemoval) {
    try {
      await this.deletion.deletePost(req.authContext.actor, await this.active(req), context(ctx), id, version(etag, 'post'), body.confirmed);
    } catch (error) { map(error); }
  }
  @Delete('community/comments/:commentId') @HttpCode(204)
  async removeComment(@Req() req: AuthenticatedRequest, @Param('commentId') id: string,
    @Headers('if-match') etag: string | undefined,
    @Headers('x-environment-context-version') ctx: string | undefined) {
    try {
      await this.deletion.deleteComment(req.authContext.actor, await this.active(req), context(ctx), id, version(etag, 'comment'));
    } catch (error) { map(error); }
  }
}
