import {
  Body,
  Controller,
  Get,
  Headers,
  Put,
  Req,
  Res,
  UseGuards,
} from '@nestjs/common';
import type { Response } from 'express';
import { IsString } from 'class-validator';
import {
  AuthSessionGuard,
  type AuthenticatedRequest,
} from '../identity-access/auth-session.guard';
import { AccountAccessError } from '../identity-access/account-access.error';
import { AuthHttpError } from '../identity-access/auth-http.error';
import {
  LearningCalendarService,
  type LearningCalendarState,
} from './learning-calendar.service';
import { ProgressError } from './progress.error';

class ChangeTimezoneBody {
  @IsString() zone!: string;
}

export interface LearningCalendarResponse {
  currentZone: string;
  pendingZone: string | null;
  transitionStartedAt: string | null;
  transitionEndsAt: string | null;
  version: number;
  currentDay: {
    id: string;
    ordinal: string;
    startsAt: string;
    endsAt: string;
    zone: string;
    transition: boolean;
  } | null;
}

export function calendarResponse(
  value: LearningCalendarState,
): LearningCalendarResponse {
  return {
    currentZone: value.currentZone,
    pendingZone: value.pendingZone,
    transitionStartedAt: value.transitionStartedAt?.toISOString() ?? null,
    transitionEndsAt: value.transitionEndsAt?.toISOString() ?? null,
    version: value.version,
    currentDay: value.currentDay
      ? {
          id: value.currentDay.id,
          ordinal: value.currentDay.ordinal.toString(),
          startsAt: value.currentDay.startsAt.toISOString(),
          endsAt: value.currentDay.endsAt.toISOString(),
          zone: value.currentDay.zone,
          transition: value.currentDay.transition,
        }
      : null,
  };
}

@Controller('me')
export class LearningCalendarController {
  constructor(private readonly calendar: LearningCalendarService) {}

  @Get('learning-calendar')
  @UseGuards(AuthSessionGuard)
  async read(
    @Req() request: AuthenticatedRequest,
    @Res({ passthrough: true }) response: Response,
  ): Promise<LearningCalendarResponse> {
    try {
      const state = await this.calendar.readCalendar(request.authContext.actor);
      response.setHeader('ETag', `"calendar-${state.version}"`);
      return calendarResponse(state);
    } catch (error) {
      if (error instanceof AccountAccessError)
        throw new AuthHttpError('UNAUTHENTICATED', 401);
      if (
        error instanceof ProgressError &&
        error.code === 'CALENDAR_NOT_INITIALIZED'
      )
        throw new AuthHttpError(error.code, 409);
      throw error;
    }
  }

  @Put('learning-timezone')
  @UseGuards(AuthSessionGuard)
  async change(
    @Req() request: AuthenticatedRequest,
    @Headers('if-match') ifMatch: string | undefined,
    @Body() body: ChangeTimezoneBody,
    @Res({ passthrough: true }) response: Response,
  ): Promise<LearningCalendarResponse> {
    const match = /^"calendar-([1-9][0-9]{0,8})"$/u.exec(ifMatch ?? '');
    if (!match) throw new AuthHttpError('CALENDAR_VERSION_REQUIRED', 400);
    try {
      const state = await this.calendar.changeTimezone(
        request.authContext.actor,
        body.zone,
        Number(match[1]),
      );
      response.setHeader('ETag', `"calendar-${state.version}"`);
      return calendarResponse(state);
    } catch (error) {
      if (error instanceof AccountAccessError)
        throw new AuthHttpError('UNAUTHENTICATED', 401);
      if (error instanceof ProgressError && error.code === 'ZONE_INVALID')
        throw new AuthHttpError(error.code, 400);
      if (
        error instanceof ProgressError &&
        [
          'CALENDAR_CONFLICT',
          'TIMEZONE_TRANSITION_PENDING',
          'CALENDAR_NOT_INITIALIZED',
        ].includes(error.code)
      )
        throw new AuthHttpError(error.code, 409);
      throw error;
    }
  }
}
