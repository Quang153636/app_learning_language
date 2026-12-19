import {
  Body,
  Controller,
  Delete,
  Get,
  HttpCode,
  Param,
  Post,
  Req,
  UseGuards,
} from '@nestjs/common';
import { IsBoolean, IsString } from 'class-validator';
import { AuthService } from './auth.service';
import { AuthHttpError, mapAuthError } from './auth-http.error';
import {
  AuthSessionGuard,
  type AuthenticatedRequest,
} from './auth-session.guard';
import { PrismaService } from '../../platform/persistence/prisma.service';

class RegistrationStartBody {
  @IsString() email!: string;
  @IsString() displayName!: string;
  @IsString() password!: string;
  @IsBoolean() termsAccepted!: boolean;
  @IsBoolean() privacyAcknowledged!: boolean;
  @IsString() termsVersion!: string;
  @IsString() privacyVersion!: string;
}

class FlowBody {
  @IsString() flowSecret!: string;
}
class OtpBody extends FlowBody {
  @IsString() code!: string;
}
class CompletionBody extends FlowBody {
  @IsString() termsVersion!: string;
  @IsString() privacyVersion!: string;
  @IsBoolean() termsAccepted!: boolean;
  @IsBoolean() privacyAcknowledged!: boolean;
}
class SessionBody {
  @IsString() email!: string;
  @IsString() password!: string;
  @IsBoolean() rememberMe!: boolean;
}
class ReauthBody {
  @IsString() password!: string;
  @IsString() operationScope!: string;
}

@Controller()
export class AuthController {
  constructor(
    private readonly auth: AuthService,
    private readonly prisma: PrismaService,
  ) {}

  @Post('registrations/email')
  @HttpCode(202)
  async start(@Body() body: RegistrationStartBody) {
    try {
      return await this.auth.startEmailRegistration(body);
    } catch (error) {
      mapAuthError(error);
    }
  }

  @Post('registrations/:attemptId/verification-requests')
  @HttpCode(202)
  async issue(@Param('attemptId') attemptId: string, @Body() body: FlowBody) {
    try {
      await this.auth.issueInitialOtp(attemptId, body.flowSecret);
      return { accepted: true };
    } catch (error) {
      if (error instanceof Error && error.message === 'FLOW_INVALID')
        return { accepted: true };
      mapAuthError(error);
    }
  }

  @Post('registrations/:attemptId/email-verifications')
  @HttpCode(200)
  async verify(@Param('attemptId') attemptId: string, @Body() body: OtpBody) {
    try {
      return await this.auth.verifyInitialOtp(
        attemptId,
        body.flowSecret,
        body.code,
      );
    } catch (error) {
      mapAuthError(error);
    }
  }

  @Post('registrations/:attemptId/completion')
  async complete(
    @Param('attemptId') attemptId: string,
    @Body() body: CompletionBody,
  ) {
    try {
      return await this.auth.completeEmailRegistration({
        attemptId,
        flowSecret: body.flowSecret,
        termsVersion: body.termsVersion,
        privacyVersion: body.privacyVersion,
        termsAccepted: body.termsAccepted,
        privacyAcknowledged: body.privacyAcknowledged,
      });
    } catch (error) {
      mapAuthError(error);
    }
  }

  @Post('sessions')
  async signIn(@Body() body: SessionBody) {
    try {
      return await this.auth.signInEmail(
        body.email,
        body.password,
        body.rememberMe,
      );
    } catch (error) {
      mapAuthError(error);
    }
  }

  @Get('me/session')
  @UseGuards(AuthSessionGuard)
  async current(@Req() request: AuthenticatedRequest) {
    const session = await this.prisma.authSession.findUnique({
      where: { id: request.authContext.sessionId },
      include: { account: { include: { activeEnvironment: true } } },
    });
    const now = Date.now();
    const idleExpiresAt = session ? new Date(session.lastUserActivityAt.getTime() + session.idleSeconds * 1000) : null;
    if (!session || session.accountId !== request.authContext.accountId || session.revokedAt ||
      session.account.status !== 'ACTIVE' || session.account.inaccessibleAt ||
      session.absoluteExpiresAt.getTime() <= now || idleExpiresAt!.getTime() <= now)
      throw new AuthHttpError('SESSION_EXPIRED', 401);
    const active = session.account.activeEnvironment;
    return {
      accountId: request.authContext.accountId,
      sessionId: request.authContext.sessionId,
      status: session.account.status,
      absoluteExpiresAt: session.absoluteExpiresAt.toISOString(),
      idleExpiresAt: idleExpiresAt!.toISOString(),
      activeEnvironmentId: active?.environmentId ?? null,
      contextVersion: active?.contextVersion?.toString() ?? '0',
    };
  }

  @Delete('me/session')
  @UseGuards(AuthSessionGuard)
  @HttpCode(204)
  async signOut(@Req() request: AuthenticatedRequest): Promise<void> {
    try {
      await this.auth.logout(request.authToken, false);
    } catch (error) {
      mapAuthError(error);
    }
  }

  @Delete('me/sessions')
  @UseGuards(AuthSessionGuard)
  @HttpCode(204)
  async signOutAll(@Req() request: AuthenticatedRequest): Promise<void> {
    try {
      await this.auth.logout(request.authToken, true);
    } catch (error) {
      mapAuthError(error);
    }
  }

  @Post('me/reauthentications')
  @UseGuards(AuthSessionGuard)
  async reauthenticate(
    @Req() request: AuthenticatedRequest,
    @Body() body: ReauthBody,
  ) {
    try {
      return await this.auth.reauthenticate(
        request.authToken,
        body.password,
        body.operationScope,
      );
    } catch (error) {
      mapAuthError(error);
    }
  }
}
