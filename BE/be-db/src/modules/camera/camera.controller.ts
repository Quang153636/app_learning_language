import {
  Body,
  Controller,
  Delete,
  Get,
  Headers,
  HttpCode,
  Inject,
  Param,
  ParseUUIDPipe,
  Post,
  Req,
  Res,
  UploadedFile,
  UseGuards,
  UseInterceptors,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import type { Response } from 'express';
import {
  AuthSessionGuard,
  type AuthenticatedRequest,
} from '../identity-access/auth-session.guard';
import { AccountAccessError } from '../identity-access/account-access.error';
import { AuthHttpError } from '../identity-access/auth-http.error';
import { EnvironmentError } from '../learning-environment/environment.error';
import { CameraService } from './camera.service';
import { CameraError } from './camera.error';
import { CAMERA_UPLOAD_LIMIT } from './domain/camera-image';
import {
  CameraSelectionBody,
  CameraVersionBody,
  type CameraResponse,
  type SelectionResponse,
} from './camera-http.dto';
import { APP_CONFIG } from '../../platform/config/config.module';
import type { AppConfig } from '../../platform/config/app-config';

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
  if (error instanceof CameraError) {
    const status =
      error.code === 'REQUEST_UNAVAILABLE'
        ? 404
        : error.code === 'IMAGE_EXPIRED' ||
            error.code === 'CONTEXT_INVALIDATED' ||
            error.code === 'VERSION_CONFLICT' ||
            error.code === 'IDEMPOTENCY_KEY_REUSE' ||
            error.code === 'OUTCOME_NOT_RECONCILED'
          ? 409
          : error.code === 'RECEIPT_EXPIRED'
            ? 410
            : 400;
    throw new AuthHttpError(error.code, status);
  }
  throw error;
}

@Controller('environments/:environmentId/camera-requests')
export class CameraController {
  constructor(
    private readonly camera: CameraService,
    @Inject(APP_CONFIG) private readonly config: AppConfig,
  ) {}

  @Post()
  @UseGuards(AuthSessionGuard)
  @UseInterceptors(
    FileInterceptor('image', {
      limits: { fileSize: CAMERA_UPLOAD_LIMIT, files: 1, fields: 1, parts: 2 },
    }),
  )
  @HttpCode(202)
  async submit(
    @Req() request: AuthenticatedRequest,
    @Res({ passthrough: true }) reply: Response,
    @Param('environmentId', new ParseUUIDPipe()) environmentId: string,
    @Headers('x-environment-context-version') version: string | undefined,
    @Headers('idempotency-key') requestKey: string | undefined,
    @Body('cloudPurposeAccepted') cloudPurposeAccepted: string | undefined,
    @Body('localFixturePurposeAccepted')
    localFixturePurposeAccepted: string | undefined,
    @UploadedFile() file: { buffer: Buffer; mimetype: string } | undefined,
  ): Promise<CameraResponse> {
    try {
      if (
        localFixturePurposeAccepted === 'true' &&
        (!this.config.d7LocalAiFixtureManifest ||
          cloudPurposeAccepted === 'true')
      )
        throw new CameraError('CLOUD_CHOICE_REQUIRED');
      const localChoice =
        localFixturePurposeAccepted === 'true' &&
        !!this.config.d7LocalAiFixtureManifest;
      const result = await this.camera.submit(
        request.authContext.actor,
        environmentId,
        contextVersion(version),
        requestKey ?? '',
        cloudPurposeAccepted === 'true',
        file,
        localChoice,
      );
      reply.setHeader(
        'Location',
        `/api/v1/camera-requests/${result.requestId}`,
      );
      return result;
    } catch (error) {
      mapError(error);
    }
  }
}

@Controller('camera-requests')
export class CameraRequestController {
  constructor(private readonly camera: CameraService) {}

  @Get(':requestId')
  @UseGuards(AuthSessionGuard)
  async read(
    @Req() request: AuthenticatedRequest,
    @Param('requestId', new ParseUUIDPipe()) id: string,
    @Headers('x-environment-context-version') version: string | undefined,
  ): Promise<CameraResponse> {
    try {
      return await this.camera.read(
        request.authContext.actor,
        id,
        contextVersion(version),
      );
    } catch (error) {
      mapError(error);
    }
  }

  @Post(':requestId/detection-retries')
  @UseGuards(AuthSessionGuard)
  @HttpCode(202)
  async retry(
    @Req() request: AuthenticatedRequest,
    @Param('requestId', new ParseUUIDPipe()) id: string,
    @Headers('x-environment-context-version') version: string | undefined,
    @Body() body: CameraVersionBody,
  ): Promise<CameraResponse> {
    try {
      return await this.camera.retry(
        request.authContext.actor,
        id,
        contextVersion(version),
        body.expectedVersion,
      );
    } catch (error) {
      mapError(error);
    }
  }

  @Delete(':requestId')
  @UseGuards(AuthSessionGuard)
  @HttpCode(204)
  async cancel(
    @Req() request: AuthenticatedRequest,
    @Param('requestId', new ParseUUIDPipe()) id: string,
    @Headers('x-environment-context-version') version: string | undefined,
    @Body() body: CameraVersionBody,
  ): Promise<void> {
    try {
      await this.camera.cancel(
        request.authContext.actor,
        id,
        contextVersion(version),
        body.expectedVersion,
      );
    } catch (error) {
      mapError(error);
    }
  }

  @Post(':requestId/selections')
  @UseGuards(AuthSessionGuard)
  @HttpCode(201)
  async select(
    @Req() request: AuthenticatedRequest,
    @Param('requestId', new ParseUUIDPipe()) id: string,
    @Headers('x-environment-context-version') version: string | undefined,
    @Body() body: CameraSelectionBody,
  ): Promise<SelectionResponse> {
    try {
      return await this.camera.select(
        request.authContext.actor,
        id,
        contextVersion(version),
        body.expectedVersion,
        body.candidateId,
      );
    } catch (error) {
      mapError(error);
    }
  }
}
