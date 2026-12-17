import {
  Body,
  Controller,
  Headers,
  Param,
  ParseUUIDPipe,
  Patch,
  Req,
  Res,
  UseGuards,
} from '@nestjs/common';
import type { Response } from 'express';
import {
  AuthSessionGuard,
  type AuthenticatedRequest,
} from '../identity-access/auth-session.guard';
import { AuthHttpError } from '../identity-access/auth-http.error';
import { AccountAccessError } from '../identity-access/account-access.error';
import { ProgressError } from './progress.error';
import { ChangeGoalBody, type GoalStateResponse } from './goal-http.dto';
import { LearningCalendarService } from './learning-calendar.service';

@Controller('me/environments')
export class GoalController {
  constructor(private readonly calendar: LearningCalendarService) {}

  @Patch(':environmentId/goal')
  @UseGuards(AuthSessionGuard)
  async change(
    @Req() request: AuthenticatedRequest,
    @Param('environmentId', new ParseUUIDPipe()) environmentId: string,
    @Headers('if-match') ifMatch: string | undefined,
    @Body() body: ChangeGoalBody,
    @Res({ passthrough: true }) response: Response,
  ): Promise<GoalStateResponse> {
    const match = /^"goal-([1-9][0-9]{0,8})"$/u.exec(ifMatch ?? '');
    if (!match) throw new AuthHttpError('GOAL_VERSION_REQUIRED', 400);
    try {
      const goal = await this.calendar.changeGoal(
        request.authContext.actor,
        environmentId,
        body.goal,
        Number(match[1]),
      );
      response.setHeader('ETag', `"goal-${goal.version}"`);
      return {
        currentGoal: goal.currentGoal,
        pendingGoal: goal.pendingGoal,
        pendingFromOrdinal: goal.pendingFromOrdinal?.toString() ?? null,
        version: goal.version,
      };
    } catch (error) {
      if (error instanceof AccountAccessError)
        throw new AuthHttpError('UNAUTHENTICATED', 401);
      if (error instanceof ProgressError)
        throw new AuthHttpError(
          error.code,
          error.code === 'GOAL_CONFLICT'
            ? 409
            : error.code === 'ENVIRONMENT_UNAVAILABLE'
              ? 404
              : 400,
        );
      throw error;
    }
  }
}
