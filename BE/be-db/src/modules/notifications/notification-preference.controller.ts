import { Body, Controller, Get, Headers, Patch, Req, Res, UseGuards } from '@nestjs/common';
import type { Response } from 'express';
import { AccountAccessError } from '../identity-access/account-access.error';
import { AuthHttpError } from '../identity-access/auth-http.error';
import { AuthSessionGuard, type AuthenticatedRequest } from '../identity-access/auth-session.guard';
import { NotificationError } from './notification.error';
import { NotificationPreferencePatchBody } from './notification-http.dto';
import { NotificationService, type NotificationPreferences } from './notification.service';

function expectedVersion(value: string | undefined): number {
  const match = /^"notification-preferences-(0|[1-9][0-9]{0,9})"$/u.exec(value ?? '');
  const version = match ? Number(match[1]) : -1;
  if (!Number.isSafeInteger(version) || version < 0 || version > 2_147_483_647)
    throw new AuthHttpError('VERSION_REQUIRED', 428);
  return version;
}
function mapError(error: unknown): never {
  if (error instanceof AccountAccessError) throw new AuthHttpError('UNAUTHENTICATED', 401);
  if (error instanceof NotificationError) throw new AuthHttpError(error.code, error.code === 'VERSION_CONFLICT' ? 412 : 400);
  throw error;
}

@Controller('me/notification-preferences')
@UseGuards(AuthSessionGuard)
export class NotificationPreferenceController {
  constructor(private readonly notifications: NotificationService) {}

  @Get()
  async read(@Req() request: AuthenticatedRequest, @Res({ passthrough: true }) response: Response): Promise<NotificationPreferences> {
    try {
      const result = await this.notifications.preferences(request.authContext.actor);
      response.setHeader('ETag', `"notification-preferences-${result.version}"`);
      return result;
    } catch (error) { mapError(error); }
  }

  @Patch()
  async update(@Req() request: AuthenticatedRequest, @Headers('if-match') etag: string | undefined,
    @Body() body: NotificationPreferencePatchBody, @Res({ passthrough: true }) response: Response): Promise<NotificationPreferences> {
    try {
      const result = await this.notifications.updatePreferences(request.authContext.actor, expectedVersion(etag), body);
      response.setHeader('ETag', `"notification-preferences-${result.version}"`);
      return result;
    } catch (error) { mapError(error); }
  }
}
