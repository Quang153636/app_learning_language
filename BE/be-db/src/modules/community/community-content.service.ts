import { Injectable } from '@nestjs/common';
import type { Prisma } from '../../platform/persistence/generated/client';
import { PrismaService } from '../../platform/persistence/prisma.service';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';
import { AccountAccessService } from '../identity-access/account-access.service';
import { EnvironmentService } from '../learning-environment/environment.service';
import { CommunityAccessService } from './community-access.service';
import { CommunityBlockService } from './community-block.service';
import { CommunityError } from './community.error';

function contentText(value: string, maximum: number): string {
  if (typeof value !== 'string') throw new CommunityError('CONTENT_INVALID');
  const normalized = value.normalize('NFC').trim();
  if (!normalized || Array.from(normalized).length > maximum ||
      /[\p{Cc}\p{Cf}\p{Cs}\p{Zl}\p{Zp}]/u.test(normalized) || !/[\p{L}\p{N}]/u.test(normalized))
    throw new CommunityError('CONTENT_INVALID');
  return normalized;
}

// Internal pending-only persistence. There is no runtime submission/publication controller.
@Injectable()
export class CommunityContentService {
  constructor(private readonly prisma: PrismaService, private readonly access: CommunityAccessService,
    private readonly blocks: CommunityBlockService, private readonly accounts: AccountAccessService,
    private readonly environments: EnvironmentService) {}

  async planEnvironmentRemovalInTransaction(tx: Prisma.TransactionClient, accountId: string, environmentId: string): Promise<{ postIds: string[]; commentIds: string[]; revisionIds: string[] }> {
    const posts = await tx.communityPost.findMany({ where: { authorAccountId: accountId, originEnvironmentId: environmentId }, select: { id: true } });
    const postIds = posts.map((post) => post.id);
    const comments = await tx.communityComment.findMany({ where: { OR: [
      { authorAccountId: accountId, originEnvironmentId: environmentId }, { postId: { in: postIds } },
    ] }, select: { id: true } });
    const selected = new Set(comments.map((comment) => comment.id));
    let frontier = [...selected];
    while (frontier.length) {
      const replies = await tx.communityComment.findMany({ where: { parentCommentId: { in: frontier } }, select: { id: true } });
      frontier = replies.map((reply) => reply.id).filter((id) => !selected.has(id));
      for (const id of frontier) selected.add(id);
    }
    const commentIds = [...selected];
    const revisions = await tx.communityContentRevision.findMany({ where: { OR: [
      { postId: { in: postIds } }, { commentId: { in: commentIds } },
      { authorAccountId: accountId, originEnvironmentId: environmentId },
    ] }, select: { id: true } });
    return { postIds, commentIds, revisionIds: revisions.map((revision) => revision.id) };
  }

  async removeEnvironmentInTransaction(tx: Prisma.TransactionClient, accountId: string, environmentId: string,
    targets: { postIds: string[]; commentIds: string[]; revisionIds: string[] }): Promise<void> {
    await tx.communityInteraction.deleteMany({ where: { OR: [
      { actorAccountId: accountId, originEnvironmentId: environmentId }, { postId: { in: targets.postIds } },
    ] } });
    await this.removeTargetsInTransaction(tx, targets);
  }

  async planPostRemovalInTransaction(tx: Prisma.TransactionClient, postId: string): Promise<{ postIds: string[]; commentIds: string[]; revisionIds: string[] }> {
    const comments = await tx.communityComment.findMany({ where: { postId }, select: { id: true } });
    const commentIds = comments.map((row) => row.id);
    const revisions = await tx.communityContentRevision.findMany({ where: { OR: [
      { postId }, { commentId: { in: commentIds } },
    ] }, select: { id: true } });
    return { postIds: [postId], commentIds, revisionIds: revisions.map((row) => row.id) };
  }

  async planCommentRemovalInTransaction(tx: Prisma.TransactionClient, commentId: string): Promise<{ postIds: string[]; commentIds: string[]; revisionIds: string[] }> {
    const selected = new Set([commentId]);
    let frontier = [commentId];
    while (frontier.length) {
      const replies = await tx.communityComment.findMany({ where: { parentCommentId: { in: frontier } }, select: { id: true } });
      frontier = replies.map((row) => row.id).filter((id) => !selected.has(id));
      for (const id of frontier) selected.add(id);
    }
    const commentIds = [...selected];
    const revisions = await tx.communityContentRevision.findMany({ where: { commentId: { in: commentIds } }, select: { id: true } });
    return { postIds: [], commentIds, revisionIds: revisions.map((row) => row.id) };
  }

  async lockRemovalTargetsInTransaction(tx: Prisma.TransactionClient,
    targets: { postIds: string[]; commentIds: string[] }): Promise<void> {
    for (const id of [...targets.postIds].sort()) await tx.$queryRaw`SELECT id FROM community_post WHERE id = ${id}::uuid FOR UPDATE`;
    for (const id of [...targets.commentIds].sort()) await tx.$queryRaw`SELECT id FROM community_comment WHERE id = ${id}::uuid FOR UPDATE`;
  }

  async removeTargetsInTransaction(tx: Prisma.TransactionClient,
    targets: { postIds: string[]; commentIds: string[]; revisionIds: string[] }): Promise<void> {
    await tx.communityInteraction.deleteMany({ where: { postId: { in: targets.postIds } } });
    await tx.communityPost.updateMany({ where: { id: { in: targets.postIds } }, data: { acceptedRevisionId: null } });
    await tx.communityComment.updateMany({ where: { id: { in: targets.commentIds } }, data: { acceptedRevisionId: null, parentCommentId: null } });
    await tx.communityContentRevision.deleteMany({ where: { id: { in: targets.revisionIds } } });
    await tx.communityComment.deleteMany({ where: { id: { in: targets.commentIds } } });
    await tx.communityPost.deleteMany({ where: { id: { in: targets.postIds } } });
  }

  async reviewTargetInTransaction(tx: Prisma.TransactionClient, kind: 'POST' | 'COMMENT', targetId: string, revisionId: string): Promise<{ accountId: string; environmentId: string; version: number }> {
    const revision = await tx.communityContentRevision.findUnique({ where: { id: revisionId } });
    if (!revision || revision.status !== 'PENDING' || (kind === 'POST' ? revision.postId !== targetId : revision.commentId !== targetId))
      throw new CommunityError('REVISION_SUPERSEDED');
    const target = kind === 'POST' ? await tx.communityPost.findUnique({ where: { id: targetId } }) : await tx.communityComment.findUnique({ where: { id: targetId } });
    if (!target || target.deletedAt || target.visibility === 'DELETED' || target.visibility === 'HIDDEN' ||
        target.authorAccountId !== revision.authorAccountId || target.originEnvironmentId !== revision.originEnvironmentId ||
        !await this.accounts.isActiveAccountInTransaction(tx, target.authorAccountId) ||
        !await this.environments.liveOriginLanguageInTransaction(tx, target.authorAccountId, target.originEnvironmentId))
      throw new CommunityError('TARGET_UNAVAILABLE');
    return { accountId: target.authorAccountId, environmentId: target.originEnvironmentId, version: target.version };
  }

  async applyRevisionDecisionInTransaction(tx: Prisma.TransactionClient, kind: 'POST' | 'COMMENT', targetId: string,
    revisionId: string, expectedVersion: number, accepted: boolean): Promise<void> {
    const target = await this.reviewTargetInTransaction(tx, kind, targetId, revisionId);
    if (target.version !== expectedVersion) throw new CommunityError('REVISION_SUPERSEDED');
    const revision = await tx.communityContentRevision.findUniqueOrThrow({ where: { id: revisionId } });
    if (kind === 'POST') {
      await tx.communityPost.update({ where: { id: targetId }, data: accepted
        ? { title: revision.title, body: revision.body, acceptedRevisionId: revisionId, visibility: 'VISIBLE', version: { increment: 1 }, editedAt: new Date() }
        : { version: { increment: 1 } } });
    } else {
      await tx.communityComment.update({ where: { id: targetId }, data: accepted
        ? { body: revision.body, acceptedRevisionId: revisionId, visibility: 'VISIBLE', version: { increment: 1 }, editedAt: new Date() }
        : { version: { increment: 1 } } });
    }
    await tx.communityContentRevision.update({ where: { id: revisionId }, data: { status: accepted ? 'ACCEPTED' : 'REJECTED', decidedAt: new Date() } });
  }

  async hideReportedContentInTransaction(tx: Prisma.TransactionClient, kind: 'POST' | 'COMMENT', targetId: string,
    acceptedRevisionId: string, expectedVersion: number, subjectAccountId: string, subjectEnvironmentId: string): Promise<void> {
    const where = { id: targetId, visibility: 'VISIBLE', deletedAt: null, acceptedRevisionId, version: expectedVersion,
      authorAccountId: subjectAccountId, originEnvironmentId: subjectEnvironmentId };
    const changed = kind === 'POST'
      ? await tx.communityPost.updateMany({ where, data: { visibility: 'HIDDEN', version: { increment: 1 } } })
      : await tx.communityComment.updateMany({ where, data: { visibility: 'HIDDEN', version: { increment: 1 } } });
    if (changed.count !== 1) throw new CommunityError('TARGET_UNAVAILABLE');
  }

  async reportableTargetInTransaction(tx: Prisma.TransactionClient, kind: 'POST' | 'COMMENT', targetId: string,
    expectedVersion: number, acceptedRevisionId: string, viewerAccountId: string, viewerEnvironmentId: string): Promise<{ accountId: string; environmentId: string }> {
    const target = kind === 'POST' ? await tx.communityPost.findUnique({ where: { id: targetId } })
      : await tx.communityComment.findUnique({ where: { id: targetId } });
    const viewerLanguage = await this.environments.liveOriginLanguageInTransaction(tx, viewerAccountId, viewerEnvironmentId);
    if (!target || !viewerLanguage || target.visibility !== 'VISIBLE' || target.deletedAt || target.version !== expectedVersion ||
        target.acceptedRevisionId !== acceptedRevisionId ||
        !await this.accounts.isActiveAccountInTransaction(tx, target.authorAccountId)) throw new CommunityError('REPORT_TARGET_INVALID');
    const originLanguage = await this.environments.liveOriginLanguageInTransaction(tx, target.authorAccountId, target.originEnvironmentId);
    if (originLanguage !== viewerLanguage) throw new CommunityError('REPORT_TARGET_INVALID');
    if (kind === 'COMMENT') {
      const comment = target as { postId: string };
      const post = await tx.communityPost.findUnique({ where: { id: comment.postId } });
      if (!post || post.visibility !== 'VISIBLE' || post.deletedAt || post.languageCode !== viewerLanguage)
        throw new CommunityError('REPORT_TARGET_INVALID');
    }
    return { accountId: target.authorAccountId, environmentId: target.originEnvironmentId };
  }

  async stagePost(actor: AuthorizedAccountActor, environmentId: string, contextVersion: bigint,
    titleInput: string, bodyInput: string): Promise<{ id: string; visibility: 'PENDING'; version: number }> {
    const title = contentText(titleInput, 100), body = contentText(bodyInput, 2000);
    return this.prisma.$transaction(async (tx) => {
      await this.access.requireEligibleInTransaction(tx, actor, environmentId, contextVersion);
      const language = await this.environments.liveOriginLanguageInTransaction(tx, actor.accountId, environmentId);
      if (!language) throw new CommunityError('CONTEXT_INVALIDATED');
      const post = await tx.communityPost.create({ data: { authorAccountId: actor.accountId, originEnvironmentId: environmentId,
        languageCode: language, visibility: 'PENDING' } });
      await tx.communityContentRevision.create({ data: { authorAccountId: actor.accountId, originEnvironmentId: environmentId,
        postId: post.id, revisionNo: 1, title, body, status: 'PENDING' } });
      return { id: post.id, visibility: 'PENDING' as const, version: post.version };
    });
  }

  async stagePostEdit(actor: AuthorizedAccountActor, environmentId: string, contextVersion: bigint,
    postId: string, expectedVersion: number, titleInput: string, bodyInput: string): Promise<{ id: string; status: 'PENDING'; revisionNo: number; version: number }> {
    const title = contentText(titleInput, 100), body = contentText(bodyInput, 2000);
    return this.prisma.$transaction(async (tx) => {
      await this.access.requireEligibleInTransaction(tx, actor, environmentId, contextVersion);
      const post = await tx.communityPost.findUnique({ where: { id: postId } });
      if (!post || post.authorAccountId !== actor.accountId || post.originEnvironmentId !== environmentId || post.deletedAt || post.visibility !== 'VISIBLE')
        throw new CommunityError('TARGET_UNAVAILABLE');
      if (post.version !== expectedVersion) throw new CommunityError('VERSION_CONFLICT');
      const pending = await tx.communityContentRevision.findFirst({ where: { postId, status: 'PENDING' } });
      if (pending) throw new CommunityError('REVISION_PENDING');
      const latest = await tx.communityContentRevision.findFirst({ where: { postId }, orderBy: { revisionNo: 'desc' } });
      const revision = await tx.communityContentRevision.create({ data: { authorAccountId: actor.accountId, originEnvironmentId: environmentId,
        postId, revisionNo: (latest?.revisionNo ?? 0) + 1, title, body, status: 'PENDING' } });
      const updated = await tx.communityPost.update({ where: { id: postId }, data: { version: { increment: 1 } } });
      return { id: revision.id, status: 'PENDING' as const, revisionNo: revision.revisionNo, version: updated.version };
    });
  }

  async stageComment(actor: AuthorizedAccountActor, environmentId: string, contextVersion: bigint,
    postId: string, parentCommentId: string | null, bodyInput: string): Promise<{ id: string; authorAccountId: string; originEnvironmentId: string; visibility: 'PENDING' }> {
    const body = contentText(bodyInput, 1000);
    return this.prisma.$transaction(async (tx) => {
      await this.access.requireEligibleInTransaction(tx, actor, environmentId, contextVersion);
      const post = await tx.communityPost.findUnique({ where: { id: postId } });
      const actorLanguage = await this.environments.liveOriginLanguageInTransaction(tx, actor.accountId, environmentId);
      if (!post || post.visibility !== 'VISIBLE' || post.deletedAt || !actorLanguage || post.languageCode !== actorLanguage ||
          !await this.accounts.isActiveAccountInTransaction(tx, post.authorAccountId) ||
          !await this.environments.liveOriginLanguageInTransaction(tx, post.authorAccountId, post.originEnvironmentId) ||
          await this.blocks.isBlockedPairInTransaction(tx, actor.accountId, post.authorAccountId))
        throw new CommunityError('TARGET_UNAVAILABLE');
      if (parentCommentId) {
        const parent = await tx.communityComment.findUnique({ where: { id: parentCommentId } });
        if (!parent || parent.postId !== postId || parent.parentCommentId || parent.visibility !== 'VISIBLE' || parent.deletedAt ||
            await this.blocks.isBlockedPairInTransaction(tx, actor.accountId, parent.authorAccountId))
          throw new CommunityError('COMMENT_PARENT_INVALID');
      }
      const comment = await tx.communityComment.create({ data: { postId, parentCommentId, authorAccountId: actor.accountId,
        originEnvironmentId: environmentId, visibility: 'PENDING' } });
      await tx.communityContentRevision.create({ data: { authorAccountId: actor.accountId, originEnvironmentId: environmentId,
        commentId: comment.id, revisionNo: 1, body, status: 'PENDING' } });
      return { id: comment.id, authorAccountId: actor.accountId, originEnvironmentId: environmentId, visibility: 'PENDING' as const };
    });
  }

  async stageCommentEdit(actor: AuthorizedAccountActor, environmentId: string, contextVersion: bigint,
    commentId: string, expectedVersion: number, bodyInput: string): Promise<{ id: string; status: 'PENDING'; revisionNo: number; version: number }> {
    const body = contentText(bodyInput, 1000);
    return this.prisma.$transaction(async (tx) => {
      await this.access.requireEligibleInTransaction(tx, actor, environmentId, contextVersion);
      const comment = await tx.communityComment.findUnique({ where: { id: commentId }, include: { post: true } });
      if (!comment || comment.authorAccountId !== actor.accountId || comment.originEnvironmentId !== environmentId || comment.deletedAt ||
          comment.visibility !== 'VISIBLE' || comment.post.visibility !== 'VISIBLE' || comment.post.deletedAt ||
          !await this.accounts.isActiveAccountInTransaction(tx, comment.post.authorAccountId) ||
          !await this.environments.liveOriginLanguageInTransaction(tx, comment.post.authorAccountId, comment.post.originEnvironmentId) ||
          await this.blocks.isBlockedPairInTransaction(tx, actor.accountId, comment.post.authorAccountId))
        throw new CommunityError('TARGET_UNAVAILABLE');
      if (comment.version !== expectedVersion) throw new CommunityError('VERSION_CONFLICT');
      if (await tx.communityContentRevision.findFirst({ where: { commentId, status: 'PENDING' } })) throw new CommunityError('REVISION_PENDING');
      const latest = await tx.communityContentRevision.findFirst({ where: { commentId }, orderBy: { revisionNo: 'desc' } });
      const revision = await tx.communityContentRevision.create({ data: { authorAccountId: actor.accountId,
        originEnvironmentId: environmentId, commentId, revisionNo: (latest?.revisionNo ?? 0) + 1, body, status: 'PENDING' } });
      const updated = await tx.communityComment.update({ where: { id: commentId }, data: { version: { increment: 1 } } });
      return { id: revision.id, status: 'PENDING' as const, revisionNo: revision.revisionNo, version: updated.version };
    });
  }

  async readVisible(actor: AuthorizedAccountActor, environmentId: string, contextVersion: bigint, postId: string): Promise<{ id: string; title: string; body: string } | null> {
    return this.prisma.$transaction(async (tx) => {
      await this.access.requireEligibleInTransaction(tx, actor, environmentId, contextVersion);
      const post = await tx.communityPost.findUnique({ where: { id: postId } });
      const currentLanguage = await this.environments.liveOriginLanguageInTransaction(tx, actor.accountId, environmentId);
      if (!post || post.visibility !== 'VISIBLE' || post.deletedAt || !post.title || !post.body || post.languageCode !== currentLanguage ||
          !await this.accounts.isActiveAccountInTransaction(tx, post.authorAccountId) ||
          !await this.environments.liveOriginLanguageInTransaction(tx, post.authorAccountId, post.originEnvironmentId) ||
          await this.blocks.isBlockedPairInTransaction(tx, actor.accountId, post.authorAccountId)) return null;
      return { id: post.id, title: post.title, body: post.body };
    });
  }
}
