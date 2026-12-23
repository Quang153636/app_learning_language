import { Injectable } from '@nestjs/common';
import { createHmac, timingSafeEqual } from 'node:crypto';
import type { CommunityComment, CommunityPost, Prisma } from '../../platform/persistence/generated/client';
import { PrismaService } from '../../platform/persistence/prisma.service';
import { AccountAccessService } from '../identity-access/account-access.service';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';
import { EnvironmentService } from '../learning-environment/environment.service';
import { ProfileService } from '../profile/profile.service';
import { CommunityAccessService } from './community-access.service';
import { CommunityBlockService } from './community-block.service';
import { CommunityError } from './community.error';

type Author = { accountId: string; displayName: string; avatar: null };
type Sort = 'NEWEST' | 'POPULAR';
type Kind = 'LIKE' | 'BOOKMARK';
type PostView = { id: string; acceptedRevisionId: string; title: string; body: string; languageCode: string; createdAt: Date; version: number;
  author: Author; likeCount: number; commentCount: number; popularity: number; likedByMe: boolean; bookmarkedByMe: boolean;
  likeVersion: number; bookmarkVersion: number };
type CommentView = { id: string; acceptedRevisionId: string; postId: string; parentCommentId: string | null; body: string; createdAt: Date; version: number; author: Author };
type OwnRevision = { id: string; status: string; revisionNo: number; title: string | null; body: string };
type OwnCommentRevision = { id: string; commentId: string; status: string; revisionNo: number; body: string };
type FeedOptions = { sort?: Sort; hasImage?: boolean; bookmarkedByMe?: boolean; topicId?: string; cursor?: string; limit?: number };
type Page<T> = { items: T[]; nextCursor: string | null };
type Cursor = { scope: string; offset: number; anchor: string };
const DAY = 86_400_000;
const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/iu;

// Internal C5.4 interface. HTTP publication waits for current Community Rules and B8 gates.
@Injectable()
export class CommunityFeedService {
  private readonly cursorKey = (() => {
    const key = process.env.AUTH_HMAC_KEY;
    if (!key || !/^[0-9a-f]{64}$/iu.test(key)) throw new Error('COMMUNITY_CURSOR_CONFIGURATION_INVALID');
    return createHmac('sha256', Buffer.from(key, 'hex')).update('LINGOLENS_COMMUNITY_CURSOR_V1').digest();
  })();

  constructor(private readonly prisma: PrismaService, private readonly access: CommunityAccessService,
    private readonly blocks: CommunityBlockService, private readonly accounts: AccountAccessService,
    private readonly environments: EnvironmentService, private readonly profiles: ProfileService) {}

  async list(actor: AuthorizedAccountActor, environmentId: string, contextVersion: bigint, options: FeedOptions): Promise<Page<PostView>> {
    const sort = options.sort ?? 'NEWEST';
    if (sort !== 'NEWEST' && sort !== 'POPULAR') throw new CommunityError('FILTER_INVALID');
    if (options.topicId !== undefined) throw new CommunityError('TOPIC_UNAVAILABLE');
    const limit = this.limit(options.limit);
    const scope = JSON.stringify({ actor: actor.accountId, environmentId, context: contextVersion.toString(), sort,
      hasImage: options.hasImage ?? null, bookmarkedByMe: options.bookmarkedByMe ?? null });
    const cursor = options.cursor ? this.readCursor(options.cursor, scope) : null;
    return this.prisma.$transaction(async (tx) => {
      await this.access.requireEligibleInTransaction(tx, actor, environmentId, contextVersion);
      const language = await this.environments.liveOriginLanguageInTransaction(tx, actor.accountId, environmentId);
      if (!language) throw new CommunityError('CONTEXT_INVALIDATED');
      if (options.hasImage === true) return { items: [], nextCursor: null };
      const rows = await tx.communityPost.findMany({ where: { languageCode: language, visibility: 'VISIBLE', deletedAt: null,
        acceptedRevisionId: { not: null } }, orderBy: [{ createdAt: 'desc' }, { id: 'desc' }] });
      const views: PostView[] = [];
      for (const post of rows) {
        const view = await this.postView(tx, actor.accountId, language, post);
        if (view && (!options.bookmarkedByMe || view.bookmarkedByMe)) views.push(view);
      }
      views.sort(sort === 'POPULAR'
        ? (a, b) => b.popularity - a.popularity || b.createdAt.getTime() - a.createdAt.getTime() || b.id.localeCompare(a.id)
        : (a, b) => b.createdAt.getTime() - a.createdAt.getTime() || b.id.localeCompare(a.id));
      const start = cursor ? views.findIndex((view) => view.id === cursor.anchor) + 1 : 0;
      if (cursor && start === 0) throw new CommunityError('CURSOR_INVALID');
      const page = views.slice(start, start + limit);
      return { items: page, nextCursor: start + limit < views.length && page.length
        ? this.writeCursor({ scope, offset: start + limit, anchor: page.at(-1)!.id }) : null };
    });
  }

  async detail(actor: AuthorizedAccountActor, environmentId: string, contextVersion: bigint, postId: string): Promise<(PostView & { ownRevision?: OwnRevision }) | { id: string; version: number; ownRevision: OwnRevision } | null> {
    this.requireId(postId);
    return this.prisma.$transaction(async (tx) => {
      await this.access.requireEligibleInTransaction(tx, actor, environmentId, contextVersion);
      const language = await this.environments.liveOriginLanguageInTransaction(tx, actor.accountId, environmentId);
      const post = await tx.communityPost.findUnique({ where: { id: postId } });
      if (!post || !language) return null;
      const visible = await this.postView(tx, actor.accountId, language, post);
      if (post.authorAccountId !== actor.accountId || post.originEnvironmentId !== environmentId || post.deletedAt ||
          post.visibility === 'DELETED' || post.visibility === 'HIDDEN') return visible;
      const revision = await tx.communityContentRevision.findFirst({ where: { postId, authorAccountId: actor.accountId,
        status: { in: ['PENDING', 'REJECTED'] } }, orderBy: { revisionNo: 'desc' } });
      if (!revision) return visible;
      const ownRevision = { id: revision.id, status: revision.status, revisionNo: revision.revisionNo,
        title: revision.title, body: revision.body };
      return visible ? { ...visible, ownRevision } : { id: post.id, version: post.version, ownRevision };
    });
  }

  async comments(actor: AuthorizedAccountActor, environmentId: string, contextVersion: bigint, postId: string,
    cursorValue?: string, pageLimit?: number): Promise<Page<CommentView> & { ownRevisions: OwnCommentRevision[] }> {
    this.requireId(postId); const limit = this.limit(pageLimit);
    const scope = JSON.stringify({ actor: actor.accountId, environmentId, context: contextVersion.toString(), postId, kind: 'COMMENTS' });
    const cursor = cursorValue ? this.readCursor(cursorValue, scope) : null;
    return this.prisma.$transaction(async (tx) => {
      await this.access.requireEligibleInTransaction(tx, actor, environmentId, contextVersion);
      const language = await this.environments.liveOriginLanguageInTransaction(tx, actor.accountId, environmentId);
      const post = await tx.communityPost.findUnique({ where: { id: postId } });
      if (!post || !language || !await this.visiblePost(tx, actor.accountId, language, post)) return { items: [], nextCursor: null, ownRevisions: [] };
      const pending = await tx.communityContentRevision.findMany({ where: { authorAccountId: actor.accountId,
        status: { in: ['PENDING', 'REJECTED'] }, comment: { postId, deletedAt: null } }, orderBy: { submittedAt: 'desc' } });
      const ownRevisions = pending.filter((row) => !!row.commentId).map((row) => ({ id: row.id,
        commentId: row.commentId!, status: row.status, revisionNo: row.revisionNo, body: row.body }));
      const rows = await tx.communityComment.findMany({ where: { postId, visibility: 'VISIBLE', deletedAt: null,
        acceptedRevisionId: { not: null } }, orderBy: [{ createdAt: 'asc' }, { id: 'asc' }] });
      const views: CommentView[] = [];
      for (const row of rows) {
        const author = await this.visibleCommentAuthor(tx, actor.accountId, language, row, post.authorAccountId);
        if (!author) continue;
        if (row.parentCommentId) {
          const parent = rows.find((item) => item.id === row.parentCommentId);
          if (!parent || !await this.visibleCommentAuthor(tx, actor.accountId, language, parent, post.authorAccountId)) continue;
        }
        views.push({ id: row.id, postId, parentCommentId: row.parentCommentId, body: row.body!, createdAt: row.createdAt,
          version: row.version, acceptedRevisionId: row.acceptedRevisionId!, author });
      }
      const start = cursor ? views.findIndex((view) => view.id === cursor.anchor) + 1 : 0;
      if (cursor && start === 0) throw new CommunityError('CURSOR_INVALID');
      const page = views.slice(start, start + limit);
      return { items: page, ownRevisions, nextCursor: start + limit < views.length && page.length
        ? this.writeCursor({ scope, offset: start + limit, anchor: page.at(-1)!.id }) : null };
    });
  }

  async setInteraction(actor: AuthorizedAccountActor, environmentId: string, contextVersion: bigint, postId: string,
    expectedPostVersion: number, kind: Kind, expectedRelationVersion: number, active: boolean) {
    this.requireId(postId);
    if ((kind !== 'LIKE' && kind !== 'BOOKMARK') || !Number.isSafeInteger(expectedRelationVersion) || expectedRelationVersion < 0 ||
      !Number.isSafeInteger(expectedPostVersion) || expectedPostVersion < 1 || typeof active !== 'boolean') throw new CommunityError('INTERACTION_INVALID');
    return this.prisma.$transaction(async (tx) => {
      await this.access.requireEligibleInTransaction(tx, actor, environmentId, contextVersion);
      const language = await this.environments.liveOriginLanguageInTransaction(tx, actor.accountId, environmentId);
      const post = await tx.communityPost.findUnique({ where: { id: postId } });
      if (!post || !language || !await this.visiblePost(tx, actor.accountId, language, post)) throw new CommunityError('TARGET_UNAVAILABLE');
      if (post.version !== expectedPostVersion) throw new CommunityError('VERSION_CONFLICT');
      const key = { postId_actorAccountId_kind: { postId, actorAccountId: actor.accountId, kind } };
      const existing = await tx.communityInteraction.findUnique({ where: key });
      if (!existing) {
        if (expectedRelationVersion !== 0) throw new CommunityError('VERSION_CONFLICT');
        if (!active) return { postId, kind, active: false, version: 0 };
        const made = await tx.communityInteraction.create({ data: { postId, actorAccountId: actor.accountId, originEnvironmentId: environmentId, kind } });
        return { postId, kind, active: true, version: made.version };
      }
      if (!await this.environments.liveOriginLanguageInTransaction(tx, actor.accountId, existing.originEnvironmentId))
        throw new CommunityError('TARGET_UNAVAILABLE');
      if (existing.active === active) {
        if (expectedRelationVersion !== existing.version && expectedRelationVersion !== existing.version - 1)
          throw new CommunityError('VERSION_CONFLICT');
        return { postId, kind, active, version: existing.version };
      }
      if (existing.version !== expectedRelationVersion) throw new CommunityError('VERSION_CONFLICT');
      const changed = await tx.communityInteraction.update({ where: key, data: { active, changedAt: new Date(), version: { increment: 1 } } });
      return { postId, kind, active, version: changed.version };
    });
  }

  private async postView(tx: Prisma.TransactionClient, viewer: string, language: string, post: CommunityPost): Promise<PostView | null> {
    if (!await this.visiblePost(tx, viewer, language, post)) return null;
    const author = await this.profiles.acceptedAttributionInTransaction(tx, post.authorAccountId);
    if (!author) return null;
    const [likes, ownLike, ownBookmark, comments] = await Promise.all([
      tx.communityInteraction.findMany({ where: { postId: post.id, kind: 'LIKE', active: true } }),
      tx.communityInteraction.findUnique({ where: { postId_actorAccountId_kind: { postId: post.id, actorAccountId: viewer, kind: 'LIKE' } } }),
      tx.communityInteraction.findUnique({ where: { postId_actorAccountId_kind: { postId: post.id, actorAccountId: viewer, kind: 'BOOKMARK' } } }),
      tx.communityComment.findMany({ where: { postId: post.id, visibility: 'VISIBLE', deletedAt: null, acceptedRevisionId: { not: null } },
        include: { acceptedRevision: true } }),
    ]);
    const now = Date.now(); let likeCount = 0; let popularity = 0; let commentCount = 0;
    for (const like of likes) {
      if (await this.blocks.isBlockedPairInTransaction(tx, post.authorAccountId, like.actorAccountId) ||
          !await this.validInteractingAccount(tx, viewer, language, like.actorAccountId, like.originEnvironmentId)) continue;
      likeCount++;
      if (like.changedAt.getTime() >= now - 7 * DAY) popularity++;
    }
    for (const comment of comments) {
      if (!await this.visibleCommentAuthor(tx, viewer, language, comment, post.authorAccountId)) continue;
      if (comment.parentCommentId) {
        const parent = comments.find((item) => item.id === comment.parentCommentId);
        if (!parent || !await this.visibleCommentAuthor(tx, viewer, language, parent, post.authorAccountId)) continue;
      }
      commentCount++;
      if (comment.acceptedRevision?.decidedAt && comment.acceptedRevision.decidedAt.getTime() >= now - 7 * DAY) popularity++;
    }
    const likedByMe = !!ownLike?.active && await this.validInteractingAccount(tx, viewer, language, viewer, ownLike.originEnvironmentId);
    const bookmarkedByMe = !!ownBookmark?.active && await this.validInteractingAccount(tx, viewer, language, viewer, ownBookmark.originEnvironmentId);
    return { id: post.id, title: post.title!, body: post.body!, languageCode: post.languageCode, createdAt: post.createdAt,
      version: post.version, acceptedRevisionId: post.acceptedRevisionId!, author, likeCount, commentCount, popularity, likedByMe,
      bookmarkedByMe, likeVersion: ownLike?.version ?? 0, bookmarkVersion: ownBookmark?.version ?? 0 };
  }

  private async visiblePost(tx: Prisma.TransactionClient, viewer: string, language: string, post: CommunityPost): Promise<boolean> {
    if (post.visibility !== 'VISIBLE' || post.deletedAt || !post.title || !post.body || post.languageCode !== language || !post.acceptedRevisionId) return false;
    const revision = await tx.communityContentRevision.findUnique({ where: { id: post.acceptedRevisionId } });
    return !!revision && revision.status === 'ACCEPTED' && revision.postId === post.id &&
      await this.validInteractingAccount(tx, viewer, language, post.authorAccountId, post.originEnvironmentId);
  }

  private async visibleCommentAuthor(tx: Prisma.TransactionClient, viewer: string, language: string, comment: CommunityComment,
    postAuthor: string): Promise<Author | null> {
    if (comment.visibility !== 'VISIBLE' || comment.deletedAt || !comment.body || !comment.acceptedRevisionId) return null;
    const revision = await tx.communityContentRevision.findUnique({ where: { id: comment.acceptedRevisionId } });
    if (!revision || revision.status !== 'ACCEPTED' || revision.commentId !== comment.id ||
      await this.blocks.isBlockedPairInTransaction(tx, postAuthor, comment.authorAccountId) ||
      !await this.validInteractingAccount(tx, viewer, language, comment.authorAccountId, comment.originEnvironmentId)) return null;
    return this.profiles.acceptedAttributionInTransaction(tx, comment.authorAccountId);
  }

  private async validInteractingAccount(tx: Prisma.TransactionClient, viewer: string, language: string, accountId: string, originId: string): Promise<boolean> {
    return await this.accounts.isActiveAccountInTransaction(tx, accountId) &&
      await this.access.isEligibleContributorInTransaction(tx, accountId) &&
      await this.environments.liveOriginLanguageInTransaction(tx, accountId, originId) === language &&
      !await this.blocks.isBlockedPairInTransaction(tx, viewer, accountId);
  }

  private limit(value?: number): number {
    if (value === undefined) return 20;
    if (!Number.isSafeInteger(value) || value < 1 || value > 50) throw new CommunityError('PAGE_INVALID');
    return value;
  }
  private requireId(id: string): void { if (!uuid.test(id)) throw new CommunityError('TARGET_UNAVAILABLE'); }
  private writeCursor(value: Cursor): string {
    const payload = Buffer.from(JSON.stringify(value)).toString('base64url');
    return `${payload}.${createHmac('sha256', this.cursorKey).update(payload).digest('base64url')}`;
  }
  private readCursor(raw: string, scope: string): Cursor {
    if (raw.length > 2048) throw new CommunityError('CURSOR_INVALID');
    const [payload, signature, extra] = raw.split('.');
    if (!payload || !signature || extra) throw new CommunityError('CURSOR_INVALID');
    const actual = Buffer.from(signature, 'base64url'); const expected = createHmac('sha256', this.cursorKey).update(payload).digest();
    if (actual.length !== expected.length || !timingSafeEqual(actual, expected)) throw new CommunityError('CURSOR_INVALID');
    try {
      const value = JSON.parse(Buffer.from(payload, 'base64url').toString('utf8')) as Cursor;
      if (value.scope !== scope || !Number.isSafeInteger(value.offset) || value.offset < 1 || !uuid.test(value.anchor)) throw new Error();
      return value;
    } catch { throw new CommunityError('CURSOR_INVALID'); }
  }
}
