import { Body, Controller, Get, Headers, HttpCode, Post, Req, Res, UseGuards } from '@nestjs/common';
import type { Response } from 'express';
import { AuthSessionGuard, type AuthenticatedRequest } from '../identity-access/auth-session.guard';
import { AuthHttpError } from '../identity-access/auth-http.error';
import { AccountAccessError } from '../identity-access/account-access.error';
import { ProfileError } from './profile.error';
import { AgeDeclarationBody, NameRevisionBody } from './profile-http.dto';
import { ProfileService, type AgeDeclarationView, type PrivateProfile, type ProfileRevisionView } from './profile.service';

function expectedVersion(value: string | undefined): number {
  const match = /^"profile-([1-9][0-9]{0,9})"$/u.exec(value ?? '');
  const version = match ? Number(match[1]) : 0;
  if (!Number.isInteger(version) || version < 1 || version > 2_147_483_647) throw new AuthHttpError('VERSION_REQUIRED', 428);
  return version;
}
function mapError(error: unknown): never {
  if (error instanceof AccountAccessError) throw new AuthHttpError('UNAUTHENTICATED', 401);
  if (error instanceof ProfileError) throw new AuthHttpError(error.code,
    error.code === 'VERSION_CONFLICT' ? 412 : ['REVISION_PENDING','AGE_REVIEW_REQUIRED'].includes(error.code) ? 409 : 400);
  throw error;
}

@Controller('me/profile')
export class PrivateProfileController {
  constructor(private readonly profile: ProfileService) {}
  @Get() @UseGuards(AuthSessionGuard)
  async read(@Req() request: AuthenticatedRequest, @Res({ passthrough: true }) reply: Response): Promise<PrivateProfile> {
    try {
      const result = await this.profile.readPrivate(request.authContext.actor);
      reply.setHeader('ETag', `"profile-${result.version}"`);
      return result;
    } catch (error) { mapError(error); }
  }
}

@Controller('me/profile/name-revisions')
export class ProfileNameRevisionController {
  constructor(private readonly profile: ProfileService) {}
  @Post() @UseGuards(AuthSessionGuard) @HttpCode(202)
  async submit(@Req() request: AuthenticatedRequest, @Headers('if-match') etag: string | undefined,
    @Body() body: NameRevisionBody, @Res({ passthrough: true }) reply: Response): Promise<ProfileRevisionView> {
    try {
      const result = await this.profile.submitName(request.authContext.actor, expectedVersion(etag), body.name);
      reply.setHeader('Location', '/api/v1/me/profile');
      reply.setHeader('ETag', `"profile-${result.profileVersion}"`);
      return result;
    } catch (error) { mapError(error); }
  }
}

@Controller('me/age-declarations')
export class AgeDeclarationController {
  constructor(private readonly profile: ProfileService) {}
  @Post() @UseGuards(AuthSessionGuard) @HttpCode(200)
  async declare(@Req() request: AuthenticatedRequest, @Headers('if-match') etag: string | undefined,
    @Body() body: AgeDeclarationBody, @Res({ passthrough: true }) reply: Response): Promise<AgeDeclarationView> {
    try {
      const result = await this.profile.declareAge(request.authContext.actor, expectedVersion(etag), body.declaration);
      reply.setHeader('ETag', `"profile-${result.version}"`);
      return result;
    } catch (error) { mapError(error); }
  }
}
