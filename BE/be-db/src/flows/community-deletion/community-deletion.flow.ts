import { Injectable } from '@nestjs/common';
import type { AuthorizedAccountActor } from '../../modules/identity-access/actor-context';
import { PrismaService } from '../../platform/persistence/prisma.service';
import { CommunityAccessService } from '../../modules/community/community-access.service';
import { CommunityContentService } from '../../modules/community/community-content.service';
import { CommunityError } from '../../modules/community/community.error';
import { ModerationService } from '../../modules/moderation/moderation.service';
import { NotificationService } from '../../modules/notifications/notification.service';

const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/iu;

// Internal U05 seam. HTTP publication remains gated by Community Rules and B8.
@Injectable()
export class CommunityDeletionFlow {
  constructor(private readonly db: PrismaService, private readonly access: CommunityAccessService,
    private readonly community: CommunityContentService, private readonly moderation: ModerationService,
    private readonly notifications: NotificationService) {}

  async deletePost(actor: AuthorizedAccountActor, environmentId: string, contextVersion: bigint,
    postId: string, expectedVersion: number, confirmed: boolean): Promise<void> {
    if (!uuid.test(postId) || !Number.isInteger(expectedVersion) || expectedVersion < 1 || confirmed !== true)
      throw new CommunityError('DELETION_INVALID');
    await this.db.$transaction(async (tx) => {
      await this.access.requireEligibleInTransaction(tx, actor, environmentId, contextVersion);
      await tx.$queryRaw`SELECT id FROM community_post WHERE id = ${postId}::uuid FOR UPDATE`;
      const post = await tx.communityPost.findUnique({ where: { id: postId } });
      if (!post || post.authorAccountId !== actor.accountId || post.originEnvironmentId !== environmentId || post.deletedAt)
        throw new CommunityError('TARGET_UNAVAILABLE');
      if (post.version !== expectedVersion) throw new CommunityError('VERSION_CONFLICT');
      const targets = await this.community.planPostRemovalInTransaction(tx, postId);
      await this.community.lockRemovalTargetsInTransaction(tx, targets);
      await this.notifications.removeCommunityTargetsInTransaction(tx, [...targets.postIds, ...targets.commentIds]);
      await this.moderation.detachDeletedContentTargetsInTransaction(tx, targets, new Date());
      await this.community.removeTargetsInTransaction(tx, targets);
      await tx.operationReceipt.deleteMany({ where: { scopeId: actor.accountId,
        outcomeRef: { in: [...targets.postIds, ...targets.commentIds] } } });
    });
  }

  async deleteComment(actor: AuthorizedAccountActor, environmentId: string, contextVersion: bigint,
    commentId: string, expectedVersion: number): Promise<void> {
    if (!uuid.test(commentId) || !Number.isInteger(expectedVersion) || expectedVersion < 1)
      throw new CommunityError('DELETION_INVALID');
    await this.db.$transaction(async (tx) => {
      await this.access.requireEligibleInTransaction(tx, actor, environmentId, contextVersion);
      await tx.$queryRaw`SELECT id FROM community_comment WHERE id = ${commentId}::uuid FOR UPDATE`;
      const comment = await tx.communityComment.findUnique({ where: { id: commentId }, include: { post: true } });
      if (!comment || comment.authorAccountId !== actor.accountId || comment.originEnvironmentId !== environmentId ||
          comment.deletedAt || comment.post.deletedAt) throw new CommunityError('TARGET_UNAVAILABLE');
      if (comment.version !== expectedVersion) throw new CommunityError('VERSION_CONFLICT');
      const targets = await this.community.planCommentRemovalInTransaction(tx, commentId);
      await this.community.lockRemovalTargetsInTransaction(tx, targets);
      await this.notifications.removeCommunityTargetsInTransaction(tx, targets.commentIds);
      await this.moderation.detachDeletedContentTargetsInTransaction(tx, targets, new Date());
      await this.community.removeTargetsInTransaction(tx, targets);
      await tx.operationReceipt.deleteMany({ where: { scopeId: actor.accountId, outcomeRef: { in: targets.commentIds } } });
    });
  }
}
