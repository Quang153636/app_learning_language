import { Controller, Delete, Get, Headers, HttpCode, Param, Put, Query, Req, Res, UseGuards, Body } from '@nestjs/common';
import { IsOptional, IsUUID } from 'class-validator';
import type { Response } from 'express';
import { AuthSessionGuard, type AuthenticatedRequest } from '../identity-access/auth-session.guard';
import { AuthHttpError } from '../identity-access/auth-http.error';
import { AccountAccessError } from '../identity-access/account-access.error';
import { CommunityBlockService, type BlockState } from './community-block.service';
import { CommunityError } from './community.error';

class BlockListQuery {
  @IsOptional() @IsUUID() accountId?: string;
  @IsOptional() @IsUUID() cursor?: string;
}

function expectedVersion(value: string | undefined): number {
  const match = /^"block-(0|[1-9][0-9]{0,9})"$/u.exec(value ?? '');
  const version = match ? Number(match[1]) : -1;
  if (!Number.isInteger(version) || version < 0 || version > 2_147_483_647) throw new AuthHttpError('VERSION_REQUIRED', 428);
  return version;
}
function mapError(error: unknown): never {
  if (error instanceof AccountAccessError) throw new AuthHttpError('UNAUTHENTICATED', 401);
  if (error instanceof CommunityError) throw new AuthHttpError(error.code,
    error.code === 'VERSION_CONFLICT' ? 412 : error.code === 'TARGET_UNAVAILABLE' ? 404 : 400);
  throw error;
}

@Controller('me/blocked-accounts')
@UseGuards(AuthSessionGuard)
export class CommunityBlockController {
  constructor(private readonly blocks: CommunityBlockService) {}

  @Get()
  async list(@Req() request: AuthenticatedRequest, @Query() query: BlockListQuery): Promise<{ items: BlockState[]; nextCursor: string | null }> {
    try {
      if (query.accountId && query.cursor) throw new AuthHttpError('VALIDATION', 400);
      if (query.accountId) return { items: [await this.blocks.exact(request.authContext.actor, query.accountId)], nextCursor: null };
      return await this.blocks.listPage(request.authContext.actor, query.cursor);
    } catch (error) { mapError(error); }
  }

  @Put(':accountId')
  async block(@Req() request: AuthenticatedRequest, @Param('accountId') accountId: string, @Headers('if-match') etag: string | undefined,
    @Body() body: Record<string, unknown>, @Res({ passthrough: true }) reply: Response): Promise<BlockState> {
    try {
      if (body && Object.keys(body).length) throw new AuthHttpError('VALIDATION', 400);
      const result = await this.blocks.set(request.authContext.actor, accountId, expectedVersion(etag), true);
      reply.setHeader('ETag', `"block-${result.version}"`);
      return result;
    } catch (error) { mapError(error); }
  }

  @Delete(':accountId') @HttpCode(204)
  async unblock(@Req() request: AuthenticatedRequest, @Param('accountId') accountId: string, @Headers('if-match') etag: string | undefined,
    @Body() body: Record<string, unknown>, @Res({ passthrough: true }) reply: Response): Promise<void> {
    try {
      if (body && Object.keys(body).length) throw new AuthHttpError('VALIDATION', 400);
      const result = await this.blocks.set(request.authContext.actor, accountId, expectedVersion(etag), false);
      reply.setHeader('ETag', `"block-${result.version}"`);
    } catch (error) { mapError(error); }
  }
}
