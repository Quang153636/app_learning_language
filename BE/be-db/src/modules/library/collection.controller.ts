import {
  Body,
  Controller,
  Delete,
  Get,
  Headers,
  HttpCode,
  Param,
  ParseUUIDPipe,
  Patch,
  Post,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import {
  AuthSessionGuard,
  type AuthenticatedRequest,
} from '../identity-access/auth-session.guard';
import { AuthHttpError } from '../identity-access/auth-http.error';
import { LibraryService } from './library.service';
import { throwLibraryHttpError } from './library-http.error';
import {
  AddMembershipsBody,
  CreateCollectionBody,
  DeleteCollectionConfirmationBody,
  RenameCollectionBody,
  type CollectionPageResponse,
  type CollectionResponse,
  type VocabularyPageResponse,
} from './library-http.dto';

function contextVersion(value: string | undefined): bigint {
  if (!value || !/^[1-9][0-9]{0,18}$/u.test(value))
    throw new AuthHttpError('CONTEXT_VERSION_REQUIRED', 400);
  return BigInt(value);
}

function collectionVersion(value: string | undefined): number {
  const match = /^"collection-([1-9][0-9]{0,8})"$/u.exec(value ?? '');
  if (!match) throw new AuthHttpError('VERSION_REQUIRED', 428);
  return Number(match[1]);
}

function mapCollection(item: CollectionResponse): CollectionResponse {
  return {
    id: item.id,
    name: item.name,
    version: item.version,
    itemCount: item.itemCount,
  };
}

@Controller('environments/:environmentId/collections')
export class CollectionController {
  constructor(private readonly library: LibraryService) {}

  @Post()
  @UseGuards(AuthSessionGuard)
  @HttpCode(201)
  async create(
    @Req() request: AuthenticatedRequest,
    @Param('environmentId', new ParseUUIDPipe()) environmentId: string,
    @Headers('x-environment-context-version') version: string | undefined,
    @Body() body: CreateCollectionBody,
  ): Promise<CollectionResponse> {
    try {
      const created = await this.library.createCollection(
        request.authContext.actor,
        environmentId,
        contextVersion(version),
        body.name,
      );
      return mapCollection(created);
    } catch (error) {
      throwLibraryHttpError(error);
    }
  }

  @Get()
  @UseGuards(AuthSessionGuard)
  async list(
    @Req() request: AuthenticatedRequest,
    @Param('environmentId', new ParseUUIDPipe()) environmentId: string,
    @Headers('x-environment-context-version') version: string | undefined,
    @Query('cursor') cursor?: string,
  ): Promise<CollectionPageResponse> {
    if (cursor !== undefined) throw new AuthHttpError('QUERY_INVALID', 400);
    try {
      const items = await this.library.listCollections(
        request.authContext.actor,
        environmentId,
        contextVersion(version),
      );
      return {
        items: items.map(mapCollection),
        nextCursor: null,
        hasMore: false,
      };
    } catch (error) {
      throwLibraryHttpError(error);
    }
  }
}

@Controller('collections')
export class CollectionMutationController {
  constructor(private readonly library: LibraryService) {}

  @Post(':collectionId/deletion-confirmations')
  @UseGuards(AuthSessionGuard)
  @HttpCode(204)
  async deleteCollection(@Req() request: AuthenticatedRequest,
    @Param('collectionId', new ParseUUIDPipe()) collectionId: string,
    @Headers('x-environment-context-version') version: string | undefined,
    @Headers('if-match') etag: string | undefined,
    @Body() _body: DeleteCollectionConfirmationBody): Promise<void> {
    try {
      const environmentId = await this.library.ownedCollectionEnvironment(request.authContext.actor, collectionId);
      await this.library.deleteCollection(request.authContext.actor, environmentId, contextVersion(version), collectionId, collectionVersion(etag));
    } catch (error) {
      if (error instanceof Error && 'code' in error && error.code === 'VERSION_CONFLICT') throw new AuthHttpError('VERSION_CONFLICT', 412);
      throwLibraryHttpError(error);
    }
  }

  @Patch(':collectionId')
  @UseGuards(AuthSessionGuard)
  async rename(
    @Req() request: AuthenticatedRequest,
    @Param('collectionId', new ParseUUIDPipe()) collectionId: string,
    @Headers('x-environment-context-version') version: string | undefined,
    @Headers('if-match') etag: string | undefined,
    @Body() body: RenameCollectionBody,
  ): Promise<CollectionResponse> {
    try {
      const environmentId = await this.library.ownedCollectionEnvironment(
        request.authContext.actor,
        collectionId,
      );
      return mapCollection(
        await this.library.renameCollection(
          request.authContext.actor,
          environmentId,
          contextVersion(version),
          collectionId,
          collectionVersion(etag),
          body.name,
        ),
      );
    } catch (error) {
      throwLibraryHttpError(error);
    }
  }

  @Delete(':collectionId/items/:itemId')
  @UseGuards(AuthSessionGuard)
  @HttpCode(204)
  async remove(
    @Req() request: AuthenticatedRequest,
    @Param('collectionId', new ParseUUIDPipe()) collectionId: string,
    @Param('itemId', new ParseUUIDPipe()) itemId: string,
    @Headers('x-environment-context-version') version: string | undefined,
    @Headers('if-match') etag: string | undefined,
  ): Promise<void> {
    try {
      const environmentId = await this.library.ownedCollectionEnvironment(
        request.authContext.actor,
        collectionId,
      );
      await this.library.removeItem(
        request.authContext.actor,
        environmentId,
        contextVersion(version),
        collectionId,
        collectionVersion(etag),
        itemId,
      );
    } catch (error) {
      throwLibraryHttpError(error);
    }
  }
}

@Controller('environments/:environmentId/collection-memberships')
export class CollectionMembershipController {
  constructor(private readonly library: LibraryService) {}

  @Post()
  @UseGuards(AuthSessionGuard)
  @HttpCode(200)
  async add(
    @Req() request: AuthenticatedRequest,
    @Param('environmentId', new ParseUUIDPipe()) environmentId: string,
    @Headers('x-environment-context-version') version: string | undefined,
    @Body() body: AddMembershipsBody,
  ): Promise<{
    acceptedPairs: { collectionId: string; itemId: string }[];
    collections: CollectionResponse[];
  }> {
    try {
      const collections = await this.library.addMemberships(
        request.authContext.actor,
        environmentId,
        contextVersion(version),
        body.pairs,
      );
      const acceptedPairs = [
        ...new Map(
          body.pairs.map((pair) => [
            `${pair.collectionId}:${pair.itemId}`,
            { collectionId: pair.collectionId, itemId: pair.itemId },
          ]),
        ).values(),
      ];
      return { acceptedPairs, collections: collections.map(mapCollection) };
    } catch (error) {
      throwLibraryHttpError(error);
    }
  }
}

@Controller('environments/:environmentId/vocabulary')
export class VocabularyBrowseController {
  constructor(private readonly library: LibraryService) {}

  @Get()
  @UseGuards(AuthSessionGuard)
  async browse(
    @Req() request: AuthenticatedRequest,
    @Param('environmentId', new ParseUUIDPipe()) environmentId: string,
    @Headers('x-environment-context-version') version: string | undefined,
    @Query() query: Record<string, string | undefined>,
  ): Promise<VocabularyPageResponse> {
    if (
      Object.keys(query).some(
        (key) =>
          ![
            'q',
            'sort',
            'limit',
            'cursor',
            'collectionId',
            'status',
            'reviewDue',
          ].includes(key),
      )
    )
      throw new AuthHttpError('QUERY_INVALID', 400);
    if (Object.values(query).some((value) => typeof value !== 'string'))
      throw new AuthHttpError('QUERY_INVALID', 400);
    if (
      query.collectionId &&
      !/^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/iu.test(
        query.collectionId,
      )
    )
      throw new AuthHttpError('QUERY_INVALID', 400);
    if (query.limit && !/^[1-9][0-9]{0,2}$/u.test(query.limit))
      throw new AuthHttpError('QUERY_INVALID', 400);
    if (
      query.reviewDue !== undefined &&
      !['true', 'false'].includes(query.reviewDue)
    )
      throw new AuthHttpError('QUERY_INVALID', 400);
    try {
      const page = await this.library.browseVocabulary(
        request.authContext.actor,
        environmentId,
        contextVersion(version),
        {
          query: query.q,
          sort: query.sort as 'newest' | 'oldest' | undefined,
          limit: query.limit ? Number(query.limit) : undefined,
          cursor: query.cursor,
          collectionId: query.collectionId,
          status: query.status as
            | 'NOT_STUDIED'
            | 'LEARNING'
            | 'NEEDS_REVIEW'
            | 'MASTERED'
            | undefined,
          reviewDue:
            query.reviewDue === undefined
              ? undefined
              : query.reviewDue === 'true',
        },
      );
      return {
        items: page.items.map((item) => ({
          id: item.id,
          environmentId: item.environmentId,
          term: item.term,
          readingText: item.readingText,
          readingKind: item.readingKind,
          meaningVi: item.meaningVi,
          exampleTarget: item.exampleTarget,
          exampleVi: item.exampleVi,
          savedAt: item.savedAt.toISOString(),
          contentVersion: item.contentVersion,
          materialVersion: item.materialVersion,
          status: item.status,
          reviewDue: item.reviewDue,
        })),
        nextCursor: page.nextCursor,
        hasMore: page.hasMore,
      };
    } catch (error) {
      throwLibraryHttpError(error);
    }
  }
}
