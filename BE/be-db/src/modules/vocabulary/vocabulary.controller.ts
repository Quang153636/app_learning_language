import { Body, Controller, Get, Headers, HttpCode, Param, ParseUUIDPipe, Patch, Post, Req, Res, UseGuards } from '@nestjs/common';
import type { Response } from 'express';
import { AuthSessionGuard, type AuthenticatedRequest } from '../identity-access/auth-session.guard';
import { AuthHttpError } from '../identity-access/auth-http.error';
import { AccountAccessError } from '../identity-access/account-access.error';
import { EnvironmentError } from '../learning-environment/environment.error';
import { CameraError } from '../camera/camera.error';
import { VocabularyService, type DraftView, type SaveResult } from './vocabulary.service';
import { VocabularyError } from './vocabulary.error';
import { EditDraftBody, RegenerateDraftBody, SaveDraftBody } from './vocabulary-http.dto';

function contextVersion(value: string | undefined): bigint {
  if (!value || !/^[1-9][0-9]{0,18}$/u.test(value)) throw new AuthHttpError('CONTEXT_VERSION_REQUIRED', 400);
  return BigInt(value);
}
function mapError(error: unknown): never {
  if (error instanceof AccountAccessError) throw new AuthHttpError('UNAUTHENTICATED', 401);
  if (error instanceof EnvironmentError) throw new AuthHttpError('CONTEXT_INVALIDATED', 409);
  if (error instanceof CameraError) throw new AuthHttpError(error.code,
    error.code === 'REQUEST_UNAVAILABLE' ? 404 : error.code === 'CANDIDATE_INVALID' ? 400 : 409);
  if (error instanceof VocabularyError) {
    const status = error.code === 'DRAFT_UNAVAILABLE' ? 404
      : ['DRAFT_INVALIDATED','VERSION_CONFLICT','DUPLICATE_REVIEW_REQUIRED','IDEMPOTENCY_KEY_REUSE','OUTCOME_UNKNOWN'].includes(error.code) ? 409
      : error.code === 'RECEIPT_EXPIRED' ? 410 : 400;
    throw new AuthHttpError(error.code, status);
  }
  throw error;
}

@Controller('camera-requests/:requestId/candidates/:candidateId/drafts')
export class VocabularyCreateController {
  constructor(private readonly vocabulary: VocabularyService) {}
  @Post() @UseGuards(AuthSessionGuard) @HttpCode(202)
  async create(@Req() request: AuthenticatedRequest, @Param('requestId', new ParseUUIDPipe()) requestId: string,
    @Param('candidateId', new ParseUUIDPipe()) candidateId: string,
    @Headers('x-environment-context-version') version: string | undefined,
    @Res({ passthrough: true }) reply: Response): Promise<DraftView> {
    try {
      const draft = await this.vocabulary.create(request.authContext.actor, requestId, candidateId, contextVersion(version));
      reply.setHeader('Location', `/api/v1/vocabulary-drafts/${draft.draftId}`);
      return draft;
    } catch (error) { mapError(error); }
  }
}

@Controller('vocabulary-drafts')
export class VocabularyDraftController {
  constructor(private readonly vocabulary: VocabularyService) {}
  @Get(':draftId') @UseGuards(AuthSessionGuard)
  async read(@Req() request: AuthenticatedRequest, @Param('draftId', new ParseUUIDPipe()) id: string, @Headers('x-environment-context-version') version: string | undefined): Promise<DraftView> {
    try { return await this.vocabulary.read(request.authContext.actor, id, contextVersion(version)); }
    catch (error) { mapError(error); }
  }
  @Patch(':draftId') @UseGuards(AuthSessionGuard)
  async edit(@Req() request: AuthenticatedRequest, @Param('draftId', new ParseUUIDPipe()) id: string, @Headers('x-environment-context-version') version: string | undefined, @Body() body: EditDraftBody): Promise<DraftView> {
    try {
      const { expectedVersion, ...edit } = body;
      return await this.vocabulary.edit(request.authContext.actor, id, contextVersion(version), expectedVersion, edit);
    } catch (error) { mapError(error); }
  }
  @Post(':draftId/regenerations') @UseGuards(AuthSessionGuard) @HttpCode(202)
  async regenerate(@Req() request: AuthenticatedRequest, @Param('draftId', new ParseUUIDPipe()) id: string, @Headers('x-environment-context-version') version: string | undefined, @Body() body: RegenerateDraftBody): Promise<DraftView> {
    try { return await this.vocabulary.regenerate(request.authContext.actor, id, contextVersion(version), body.expectedVersion, body.reason); }
    catch (error) { mapError(error); }
  }
  @Post(':draftId/save') @UseGuards(AuthSessionGuard) @HttpCode(201)
  async save(@Req() request: AuthenticatedRequest, @Res({ passthrough: true }) reply: Response,
    @Param('draftId', new ParseUUIDPipe()) id: string, @Headers('x-environment-context-version') version: string | undefined,
    @Headers('idempotency-key') key: string | undefined, @Body() body: SaveDraftBody): Promise<SaveResult> {
    try {
      const result = await this.vocabulary.save(request.authContext.actor, id, contextVersion(version), key ?? '', body);
      if (result.replayed) reply.status(200);
      return result;
    } catch (error) { mapError(error); }
  }
}
