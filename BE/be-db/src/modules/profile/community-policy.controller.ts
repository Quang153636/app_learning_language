import { Body, Controller, Get, Post, Req, UseGuards } from '@nestjs/common';
import { IsString, MaxLength, MinLength } from 'class-validator';
import {
  AuthSessionGuard,
  type AuthenticatedRequest,
} from '../identity-access/auth-session.guard';
import { AccountAccessError } from '../identity-access/account-access.error';
import { AuthHttpError } from '../identity-access/auth-http.error';
import { ProfileError } from './profile.error';
import { CommunityPolicyService } from './community-policy.service';

class RulesBody {
  @IsString() @MinLength(1) @MaxLength(160) rulesVersion!: string;
}
function map(error: unknown): never {
  if (error instanceof AccountAccessError)
    throw new AuthHttpError('UNAUTHENTICATED', 401);
  if (
    error instanceof ProfileError &&
    error.code === 'REGISTRATION_POLICY_REQUIRED'
  )
    throw new AuthHttpError(error.code, 403);
  if (error instanceof ProfileError)
    throw new AuthHttpError(
      error.code,
      error.code === 'POLICY_UNAVAILABLE' ? 503 : 409,
    );
  throw error;
}
// These controllers are intentionally registered by the isolated test harness only.
@Controller('policies/current')
export class CommunityPolicyController {
  constructor(private readonly policy: CommunityPolicyService) {}
  @Get() read() {
    try {
      return this.policy.read();
    } catch (error) {
      map(error);
    }
  }
}
@Controller('me/community-rule-acceptances')
@UseGuards(AuthSessionGuard)
export class CommunityAcceptanceController {
  constructor(private readonly policy: CommunityPolicyService) {}
  @Post() async accept(
    @Req() request: AuthenticatedRequest,
    @Body() body: RulesBody,
  ) {
    try {
      return await this.policy.accept(
        request.authContext.actor,
        body.rulesVersion,
      );
    } catch (error) {
      map(error);
    }
  }
}
