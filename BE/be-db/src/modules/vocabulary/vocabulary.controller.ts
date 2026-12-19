import { Body, Controller, Get, Headers, HttpCode, Param, ParseUUIDPipe, Patch, Post, Query, Req, Res, StreamableFile, UseGuards } from '@nestjs/common';
import type { Response } from 'express';
import { AuthSessionGuard, type AuthenticatedRequest } from '../identity-access/auth-session.guard';
import { AuthHttpError } from '../identity-access/auth-http.error';
import { AccountAccessError } from '../identity-access/account-access.error';
import { EnvironmentError } from '../learning-environment/environment.error';
import { CameraError } from '../camera/camera.error';
import { VocabularyService, type DraftView, type SaveResult } from './vocabulary.service';
import { VocabularyItemService, type VocabularyItemView } from './vocabulary-item.service';
import { VocabularyError } from './vocabulary.error';
import { DeleteVocabularyConfirmationBody, EditDraftBody, EditSavedVocabularyBody, PronunciationReferenceDto, RegenerateDraftBody, SaveDraftBody } from './vocabulary-http.dto';
import { PronunciationService, type AudioAvailability } from './pronunciation.service';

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
    const status = error.code === 'DRAFT_UNAVAILABLE' || error.code === 'ITEM_UNAVAILABLE' || error.code === 'AUDIO_UNAVAILABLE' ? 404
      : ['DRAFT_INVALIDATED','VERSION_CONFLICT','DUPLICATE_REVIEW_REQUIRED','IDEMPOTENCY_KEY_REUSE','OUTCOME_UNKNOWN'].includes(error.code) ? 409
      : error.code === 'RECEIPT_EXPIRED' ? 410 : 400;
    throw new AuthHttpError(error.code, status);
  }
  throw error;
}

function itemVersion(value: string | undefined): number {
  const match = /^"vocabulary-([1-9][0-9]{0,9})"$/u.exec(value ?? '');
  const version = match ? Number(match[1]) : 0;
  if (!Number.isInteger(version) || version < 1 || version > 2_147_483_647) throw new AuthHttpError('VERSION_REQUIRED', 428);
  return version;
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

@Controller('vocabulary-items')
export class VocabularyItemController {
  constructor(private readonly items: VocabularyItemService) {}
  @Post(':itemId/deletion-confirmations') @UseGuards(AuthSessionGuard) @HttpCode(204)
  async delete(@Req() request: AuthenticatedRequest, @Param('itemId', new ParseUUIDPipe()) id: string,
    @Headers('x-environment-context-version') version: string | undefined,
    @Headers('if-match') etag: string | undefined, @Body() _body: DeleteVocabularyConfirmationBody): Promise<void> {
    try { await this.items.delete(request.authContext.actor, id, contextVersion(version), itemVersion(etag)); }
    catch (error) {
      if (error instanceof VocabularyError && error.code === 'VERSION_CONFLICT') throw new AuthHttpError('VERSION_CONFLICT', 412);
      mapError(error);
    }
  }
  @Get(':itemId') @UseGuards(AuthSessionGuard)
  async read(@Req() request: AuthenticatedRequest, @Res({ passthrough: true }) reply: Response,
    @Param('itemId', new ParseUUIDPipe()) id: string,
    @Headers('x-environment-context-version') version: string | undefined): Promise<VocabularyItemView> {
    try {
      const result = await this.items.read(request.authContext.actor, id, contextVersion(version));
      reply.setHeader('ETag', `"vocabulary-${result.contentVersion}"`);
      return result;
    } catch (error) { mapError(error); }
  }
  @Patch(':itemId') @UseGuards(AuthSessionGuard)
  async edit(@Req() request: AuthenticatedRequest, @Res({ passthrough: true }) reply: Response,
    @Param('itemId', new ParseUUIDPipe()) id: string,
    @Headers('x-environment-context-version') version: string | undefined,
    @Headers('if-match') etag: string | undefined, @Body() body: EditSavedVocabularyBody): Promise<VocabularyItemView> {
    try {
      const { duplicateReview, ...edit } = body;
      const result = await this.items.edit(request.authContext.actor, id, contextVersion(version), itemVersion(etag), edit, duplicateReview);
      reply.setHeader('ETag', `"vocabulary-${result.contentVersion}"`);
      return result;
    } catch (error) {
      if (error instanceof VocabularyError && error.code === 'VERSION_CONFLICT') throw new AuthHttpError('VERSION_CONFLICT', 412);
      mapError(error);
    }
  }
}

@Controller('pronunciations')
export class PronunciationController {
  constructor(private readonly pronunciations: PronunciationService) {}

  @Get() @UseGuards(AuthSessionGuard)
  async read(@Req() request: AuthenticatedRequest, @Query() query: PronunciationReferenceDto,
    @Headers('x-environment-context-version') version: string | undefined): Promise<AudioAvailability> {
    try { return await this.pronunciations.read(request.authContext.actor, query, query.contentVersion, contextVersion(version)); }
    catch (error) { mapError(error); }
  }

  @Get('audio') @UseGuards(AuthSessionGuard)
  async audio(@Req() request: AuthenticatedRequest, @Query() query: PronunciationReferenceDto,
    @Headers('x-environment-context-version') version: string | undefined,
    @Res({ passthrough: true }) reply: Response): Promise<StreamableFile> {
    try {
      const bytes = await this.pronunciations.audio(request.authContext.actor, query, query.contentVersion, contextVersion(version));
      reply.setHeader('Cache-Control', 'private, no-store');
      return new StreamableFile(bytes, { type: 'audio/wav', disposition: 'inline' });
    } catch (error) { mapError(error); }
  }
}

@Controller('pronunciation-requests')
export class PronunciationRequestController {
  constructor(private readonly pronunciations: PronunciationService) {}
  @Post() @UseGuards(AuthSessionGuard) @HttpCode(202)
  async request(@Req() request: AuthenticatedRequest, @Body() body: PronunciationReferenceDto,
    @Headers('x-environment-context-version') version: string | undefined,
    @Res({ passthrough: true }) reply: Response): Promise<AudioAvailability> {
    try {
      const result = await this.pronunciations.request(request.authContext.actor, body, body.contentVersion, contextVersion(version));
      const query = new URLSearchParams({ ...(body.draftId ? { draftId: body.draftId } : { itemId: body.itemId! }), contentVersion: String(body.contentVersion) });
      reply.setHeader('Location', `/api/v1/pronunciations?${query.toString()}`);
      return result;
    } catch (error) { mapError(error); }
  }
}
