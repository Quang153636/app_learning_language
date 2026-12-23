// Only Nest's isolated test module imports this controller.
import {
  Injectable,
  type CanActivate,
  type ExecutionContext,
  Get,
  Query,
  Body,
  Controller,
  Headers,
  HttpCode,
  Post,
  Req,
  UseGuards,
} from '@nestjs/common';
import { plainToInstance } from 'class-transformer';
import {
  IsOptional,
  IsString,
  MaxLength,
  IsIn,
  IsInt,
  IsUUID,
  Matches,
  Min,
  Max,
  validateSync,
} from 'class-validator';
import {
  AuthSessionGuard,
  type AuthenticatedRequest,
} from '../src/modules/identity-access/auth-session.guard';
import { AuthHttpError } from '../src/modules/identity-access/auth-http.error';
import { AccountAccessError } from '../src/modules/identity-access/account-access.error';
import { EnvironmentService } from '../src/modules/learning-environment/environment.service';
import { EnvironmentError } from '../src/modules/learning-environment/environment.error';
import { CommunityError } from '../src/modules/community/community.error';
import { ModerationError } from '../src/modules/moderation/moderation.error';
import { ModerationSafetyService } from '../src/modules/moderation/moderation-safety.service';
import { ModerationService } from '../src/modules/moderation/moderation.service';

class Page {
  @IsOptional() @IsString() @MaxLength(256) cursor?: string;
  @IsOptional() @Matches(/^(?:[1-9]|[1-4][0-9]|50)$/) limit?: string;
}
class Source {
  @IsIn(['POST', 'COMMENT']) targetKind!: 'POST' | 'COMMENT';
  @IsUUID() targetId!: string;
  @IsInt() @Min(1) @Max(2147483647) targetVersion!: number;
}
class Issue extends Source {
  @IsUUID() acceptedRevisionId!: string;
}
class Direct extends Source {
  @IsUUID() targetRevisionId!: string;
  @IsUUID() submissionKey!: string;
  @IsIn([
    'HARASSMENT',
    'SEXUAL_EXPLOITATION',
    'CHILD_SAFETY',
    'PRIVACY',
    'SPAM',
    'INTELLECTUAL_PROPERTY',
    'OTHER',
  ])
  reasonCode!: string;
}
class Referenced {
  @IsIn(['ACCOUNT', 'POST', 'COMMENT']) targetKind!:
    'ACCOUNT' | 'POST' | 'COMMENT';
  @Matches(/^[0-9a-f]{64}$/) reference!: string;
  @IsUUID() targetAccountId!: string;
  @IsUUID() submissionKey!: string;
  @IsIn([
    'HARASSMENT',
    'SEXUAL_EXPLOITATION',
    'CHILD_SAFETY',
    'PRIVACY',
    'SPAM',
    'INTELLECTUAL_PROPERTY',
    'OTHER',
  ])
  reasonCode!: string;
}
function parse<T extends object>(type: new () => T, raw: object) {
  const dto = plainToInstance(type, raw);
  if (validateSync(dto, { whitelist: true, forbidNonWhitelisted: true }).length)
    throw new AuthHttpError('VALIDATION', 400);
  return dto;
}
function map(error: unknown): never {
  if (error instanceof AccountAccessError)
    throw new AuthHttpError('UNAUTHENTICATED', 401);
  if (error instanceof EnvironmentError)
    throw new AuthHttpError('CONTEXT_INVALIDATED', 409);
  if (error instanceof ModerationError || error instanceof CommunityError) {
    if (error.code === 'COMMUNITY_INELIGIBLE')
      throw new AuthHttpError(error.code, 403);
    if (['SUBMISSION_CONFLICT', 'CONTEXT_INVALIDATED'].includes(error.code))
      throw new AuthHttpError(error.code, 409);
    if (['REPORT_INVALID', 'CURSOR_INVALID'].includes(error.code))
      throw new AuthHttpError(error.code, 400);
    throw new AuthHttpError('REPORT_TARGET_INVALID', 404);
  }
  throw error;
}

// Single-process test bounds. Never use forwarded headers or a caller-supplied Account.
@Injectable()
class SafetyQuota implements CanActivate {
  private readonly buckets = new Map<string, number[]>();
  canActivate(context: ExecutionContext): boolean {
    const http = context.switchToHttp();
    const req = http.getRequest<AuthenticatedRequest>();
    const now = Date.now();
    const account = req.authContext.accountId;
    const purpose = context.getHandler().name;
    for (const [key, times] of this.buckets) {
      while (times.length && times[0] <= now - 60000) times.shift();
      if (!times.length) this.buckets.delete(key);
    }
    const limits: [string, number][] = [
      ['all', 120],
      ['source:' + req.socket.remoteAddress, 60],
      ['actor:' + account, 24],
      [purpose + ':' + account, purpose === 'mine' ? 12 : 8],
    ];
    let wait = 0;
    for (const [key, limit] of limits) {
      const times = this.buckets.get(key);
      if (times && times.length >= limit)
        wait = Math.max(wait, times[0] + 60000 - now);
    }
    if (wait > 0) {
      http
        .getResponse<{ setHeader(name: string, value: string): void }>()
        .setHeader('Retry-After', String(Math.ceil(wait / 1000)));
      throw new AuthHttpError('RATE_LIMITED', 429);
    }
    for (const [key] of limits) {
      const times = this.buckets.get(key) ?? [];
      times.push(now);
      this.buckets.set(key, times);
    }
    return true;
  }
}
@Controller()
@UseGuards(AuthSessionGuard, SafetyQuota)
export class D11SafetyController {
  constructor(
    private readonly env: EnvironmentService,
    private readonly safety: ModerationSafetyService,
    private readonly moderation: ModerationService,
  ) {}
  private async context(req: AuthenticatedRequest, value?: string) {
    if (!value || !/^[1-9][0-9]{0,18}$/.test(value))
      throw new AuthHttpError('CONTEXT_REQUIRED', 428);
    const actor = req.authContext.actor;
    const active = (await this.env.listOwned(actor)).find((row) => row.active);
    if (!active) throw new AuthHttpError('CONTEXT_INVALIDATED', 409);
    return [actor, active.id, BigInt(value)] as const;
  }
  @Get('me/moderation-cases')
  async mine(@Req() req: AuthenticatedRequest, @Query() page: Page) {
    try {
      return await this.safety.ownCases(
        req.authContext.actor,
        Number(page.limit ?? 20),
        page.cursor,
      );
    } catch (error) {
      map(error);
    }
  }
  @Post('community/report-references')
  async issue(
    @Req() req: AuthenticatedRequest,
    @Headers('x-environment-context-version') version: string | undefined,
    @Body() body: Issue,
  ) {
    try {
      return await this.safety.issue(
        ...(await this.context(req, version)),
        body.targetKind,
        body.targetId,
        body.targetVersion,
        body.acceptedRevisionId,
      );
    } catch (error) {
      map(error);
    }
  }
  @Post('community/reports')
  @HttpCode(202)
  async submit(
    @Req() req: AuthenticatedRequest,
    @Headers('x-environment-context-version') version: string | undefined,
    @Body() body: unknown,
  ) {
    if (!body || typeof body !== 'object' || Array.isArray(body))
      throw new AuthHttpError('VALIDATION', 400);
    try {
      const ctx = await this.context(req, version);
      const receipt =
        'reference' in body
          ? await this.safety.report(...ctx, parse(Referenced, body))
          : await this.moderation.submitReport(...ctx, parse(Direct, body));
      return { id: receipt.id, status: receipt.status };
    } catch (error) {
      map(error);
    }
  }
}
