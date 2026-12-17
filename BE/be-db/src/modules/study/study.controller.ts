import {
  Body,
  Controller,
  Delete,
  Get,
  Headers,
  HttpCode,
  Param,
  ParseUUIDPipe,
  Post,
  Put,
  Req,
  UseGuards,
} from '@nestjs/common';
import {
  AuthSessionGuard,
  type AuthenticatedRequest,
} from '../identity-access/auth-session.guard';
import { AuthHttpError } from '../identity-access/auth-http.error';
import { AccountAccessError } from '../identity-access/account-access.error';
import { EnvironmentError } from '../learning-environment/environment.error';
import {
  StartStudyBody,
  RevealBody,
  AssessFlashcardBody,
  StudyVersionBody,
  type AssessmentResponse,
  type StudySessionResponse,
  type StudyQuestionResponse,
} from './study-http.dto';
import { StudyService } from './study.service';
import { StudyAssessmentService } from './study-assessment.service';
import { StudyError } from './study.error';

function contextVersion(value: string | undefined): bigint {
  if (!value || !/^[1-9][0-9]{0,18}$/u.test(value))
    throw new AuthHttpError('CONTEXT_VERSION_REQUIRED', 400);
  return BigInt(value);
}
function mapError(error: unknown): never {
  if (error instanceof AccountAccessError)
    throw new AuthHttpError('UNAUTHENTICATED', 401);
  if (error instanceof EnvironmentError)
    throw new AuthHttpError('CONTEXT_INVALIDATED', 409);
  if (error instanceof StudyError) {
    const code = error.code;
    const status = code.includes('UNAVAILABLE')
      ? 404
      : code.includes('INVALIDATED') ||
          code.includes('CONFLICT') ||
          code.includes('REUSE')
        ? 409
        : code === 'SOURCE_TOO_BROAD'
          ? 422
          : 400;
    throw new AuthHttpError(code, status);
  }
  throw error;
}

@Controller('environments/:environmentId/study-sessions')
export class StartStudyController {
  constructor(private readonly study: StudyService) {}
  @Post()
  @UseGuards(AuthSessionGuard)
  @HttpCode(201)
  async start(
    @Req() request: AuthenticatedRequest,
    @Param('environmentId', new ParseUUIDPipe()) environmentId: string,
    @Headers('x-environment-context-version') version: string | undefined,
    @Headers('idempotency-key') requestKey: string | undefined,
    @Body() body: StartStudyBody,
  ): Promise<StudySessionResponse> {
    try {
      return await this.study.start(
        request.authContext.actor,
        environmentId,
        contextVersion(version),
        {
          mode: body.mode,
          sourceKind: body.sourceKind,
          collectionId: body.collectionId,
          requestKey: requestKey ?? '',
        },
      );
    } catch (error) {
      mapError(error);
    }
  }
}

@Controller('study-sessions')
export class StudyController {
  constructor(
    private readonly study: StudyService,
    private readonly assessments: StudyAssessmentService,
  ) {}
  @Get(':studySessionId')
  @UseGuards(AuthSessionGuard)
  async read(
    @Req() request: AuthenticatedRequest,
    @Param('studySessionId', new ParseUUIDPipe()) id: string,
    @Headers('x-environment-context-version') version: string | undefined,
  ): Promise<StudySessionResponse> {
    try {
      return await this.study.read(
        request.authContext.actor,
        id,
        contextVersion(version),
      );
    } catch (error) {
      mapError(error);
    }
  }
  @Post(':studySessionId/questions/:questionId/reveal')
  @UseGuards(AuthSessionGuard)
  @HttpCode(200)
  async reveal(
    @Req() request: AuthenticatedRequest,
    @Param('studySessionId', new ParseUUIDPipe()) id: string,
    @Param('questionId', new ParseUUIDPipe()) questionId: string,
    @Headers('x-environment-context-version') version: string | undefined,
    @Body() body: RevealBody,
  ): Promise<StudyQuestionResponse> {
    try {
      return await this.study.reveal(
        request.authContext.actor,
        id,
        questionId,
        contextVersion(version),
        body.expectedVersion,
      );
    } catch (error) {
      mapError(error);
    }
  }
  @Put(':studySessionId/questions/:questionId/assessment')
  @UseGuards(AuthSessionGuard)
  async assess(
    @Req() request: AuthenticatedRequest,
    @Param('studySessionId', new ParseUUIDPipe()) id: string,
    @Param('questionId', new ParseUUIDPipe()) questionId: string,
    @Headers('x-environment-context-version') version: string | undefined,
    @Body() body: AssessFlashcardBody,
  ): Promise<AssessmentResponse> {
    try {
      if (Number(!!body.rating) + Number(!!body.optionId) !== 1)
        throw new StudyError('ASSESSMENT_INVALID');
      return body.optionId
        ? await this.assessments.assessQuiz(
            request.authContext.actor,
            id,
            questionId,
            contextVersion(version),
            { optionId: body.optionId, expectedVersion: body.expectedVersion },
          )
        : await this.assessments.assessFlashcard(
            request.authContext.actor,
            id,
            questionId,
            contextVersion(version),
            { rating: body.rating!, expectedVersion: body.expectedVersion },
          );
    } catch (error) {
      mapError(error);
    }
  }

  @Post(':studySessionId/pause')
  @UseGuards(AuthSessionGuard)
  @HttpCode(200)
  async pause(
    @Req() request: AuthenticatedRequest,
    @Param('studySessionId', new ParseUUIDPipe()) id: string,
    @Headers('x-environment-context-version') version: string | undefined,
    @Body() body: StudyVersionBody,
  ): Promise<StudySessionResponse & { assessedCount: number }> {
    try {
      return await this.study.changeStatus(
        request.authContext.actor,
        id,
        contextVersion(version),
        body.expectedVersion,
        'PAUSE',
      );
    } catch (error) {
      mapError(error);
    }
  }
  @Post(':studySessionId/resume')
  @UseGuards(AuthSessionGuard)
  @HttpCode(200)
  async resume(
    @Req() request: AuthenticatedRequest,
    @Param('studySessionId', new ParseUUIDPipe()) id: string,
    @Headers('x-environment-context-version') version: string | undefined,
    @Body() body: StudyVersionBody,
  ): Promise<StudySessionResponse> {
    try {
      return await this.study.resume(
        request.authContext.actor,
        id,
        contextVersion(version),
        body.expectedVersion,
      );
    } catch (error) {
      mapError(error);
    }
  }
  @Post(':studySessionId/completion')
  @UseGuards(AuthSessionGuard)
  @HttpCode(200)
  async complete(
    @Req() request: AuthenticatedRequest,
    @Param('studySessionId', new ParseUUIDPipe()) id: string,
    @Headers('x-environment-context-version') version: string | undefined,
    @Body() body: StudyVersionBody,
  ): Promise<StudySessionResponse & { assessedCount: number }> {
    try {
      return await this.study.changeStatus(
        request.authContext.actor,
        id,
        contextVersion(version),
        body.expectedVersion,
        'COMPLETE',
      );
    } catch (error) {
      mapError(error);
    }
  }
  @Delete(':studySessionId')
  @UseGuards(AuthSessionGuard)
  @HttpCode(204)
  async abandon(
    @Req() request: AuthenticatedRequest,
    @Param('studySessionId', new ParseUUIDPipe()) id: string,
    @Headers('x-environment-context-version') version: string | undefined,
    @Headers('if-match') etag: string | undefined,
  ): Promise<void> {
    const match = /^"study-([1-9][0-9]{0,8})"$/u.exec(etag ?? '');
    if (!match) throw new AuthHttpError('VERSION_REQUIRED', 428);
    try {
      await this.study.changeStatus(
        request.authContext.actor,
        id,
        contextVersion(version),
        Number(match[1]),
        'ABANDON',
      );
    } catch (error) {
      mapError(error);
    }
  }
}
