import { Inject, Injectable } from '@nestjs/common';
import type { Prisma } from '../../platform/persistence/generated/client';
import { PrismaService } from '../../platform/persistence/prisma.service';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';
import { AccountAccessService } from '../identity-access/account-access.service';
import { CommunityAccessService } from '../community/community-access.service';
import { CommunityContentService } from '../community/community-content.service';
import { CommunityError } from '../community/community.error';
import { ProfileService } from '../profile/profile.service';
import { MODERATION_AUTHORITY, type ModerationAuthority } from './moderation-authority';
import { ModerationError } from './moderation.error';

export type ReviewKind = 'POST' | 'COMMENT' | 'PROFILE_NAME';
export type DecisionAction = 'ACCEPT_REVISION' | 'REJECT_REVISION' | 'HIDE_CONTENT';
export interface ReportIntent { targetKind: 'POST' | 'COMMENT'; targetId: string; targetVersion: number;
  targetRevisionId: string; reasonCode: string; submissionKey: string }
const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/iu;
const reportReasons = new Set(['HARASSMENT', 'SEXUAL_EXPLOITATION', 'CHILD_SAFETY', 'PRIVACY', 'SPAM', 'INTELLECTUAL_PROPERTY', 'OTHER']);

@Injectable()
export class ModerationService {
  constructor(private readonly prisma: PrismaService, private readonly community: CommunityContentService,
    private readonly profile: ProfileService, private readonly access: CommunityAccessService,
    private readonly accountAccess: AccountAccessService,
    @Inject(MODERATION_AUTHORITY) private readonly authority: ModerationAuthority) {}

  // Account deletion overrides ordinary audit retention. A report from the
  // deleted reporter must not retain their identity; hiding of a survivor's
  // content remains on the content row and is deliberately untouched.
  async removeAccountCasesInTransaction(tx: Prisma.TransactionClient, accountId: string): Promise<void> {
    const cases = await tx.moderationCase.findMany({ where: { OR: [
      { reporterAccountId: accountId }, { subjectAccountId: accountId },
    ] }, select: { id: true } });
    if (!cases.length) return;
    const ids = cases.map((row) => row.id);
    await tx.moderationDecision.deleteMany({ where: { caseId: { in: ids } } });
    await tx.moderationCase.deleteMany({ where: { id: { in: ids } } });
  }

  async detachDeletedEnvironmentTargetsInTransaction(tx: Prisma.TransactionClient, accountId: string, environmentId: string,
    targets: { postIds: string[]; commentIds: string[]; revisionIds: string[] }, deletedAt: Date): Promise<void> {
    const targetIds = [...targets.postIds, ...targets.commentIds];
    const cases = await tx.moderationCase.findMany({ where: { OR: [
      { subjectAccountId: accountId, subjectEnvironmentId: environmentId }, { targetId: { in: targetIds } },
      { targetKind: 'ACCOUNT', targetRevisionId: { in: targets.revisionIds } },
    ] }, select: { id: true, status: true } });
    if (targets.revisionIds.length) await tx.moderationDecision.updateMany({ where: { contentRevisionId: { in: targets.revisionIds } },
      data: { contentRevisionId: null, contentRedactedAt: deletedAt } });
    if (!cases.length) return;
    const closedIds = cases.filter((item) => item.status === 'CLOSED').map((item) => item.id);
    const openIds = cases.filter((item) => item.status !== 'CLOSED').map((item) => item.id);
    if (closedIds.length) await tx.moderationCase.updateMany({ where: { id: { in: closedIds } },
      data: { targetRevisionId: null, targetDeletedAt: deletedAt, version: { increment: 1 } } });
    if (openIds.length) await tx.moderationCase.updateMany({ where: { id: { in: openIds } },
      data: { targetRevisionId: null, targetDeletedAt: deletedAt, status: 'TARGET_DELETED', closedAt: deletedAt, version: { increment: 1 } } });
    await this.purgeExpiredDeletedTargetsInTransaction(tx, deletedAt, cases.map((item) => item.id));
  }

  async purgeExpiredDeletedTargets(now: Date): Promise<number> {
    return this.prisma.$transaction((tx) => this.purgeExpiredDeletedTargetsInTransaction(tx, now));
  }

  async detachDeletedContentTargetsInTransaction(tx: Prisma.TransactionClient,
    targets: { postIds: string[]; commentIds: string[]; revisionIds: string[] }, deletedAt: Date): Promise<void> {
    const targetIds = [...targets.postIds, ...targets.commentIds];
    const cases = await tx.moderationCase.findMany({ where: { OR: [
      { targetKind: { in: ['POST', 'COMMENT'] }, targetId: { in: targetIds } },
      { targetKind: 'ACCOUNT', targetRevisionId: { in: targets.revisionIds } },
    ] }, select: { id: true, status: true } });
    if (targets.revisionIds.length) await tx.moderationDecision.updateMany({ where: { contentRevisionId: { in: targets.revisionIds } },
      data: { contentRevisionId: null, contentRedactedAt: deletedAt } });
    const closedIds = cases.filter((row) => row.status === 'CLOSED').map((row) => row.id);
    const openIds = cases.filter((row) => row.status !== 'CLOSED').map((row) => row.id);
    if (closedIds.length) await tx.moderationCase.updateMany({ where: { id: { in: closedIds } },
      data: { targetRevisionId: null, targetDeletedAt: deletedAt, version: { increment: 1 } } });
    if (openIds.length) await tx.moderationCase.updateMany({ where: { id: { in: openIds } },
      data: { targetRevisionId: null, targetDeletedAt: deletedAt, status: 'TARGET_DELETED', closedAt: deletedAt, version: { increment: 1 } } });
    await this.purgeExpiredDeletedTargetsInTransaction(tx, deletedAt, cases.map((row) => row.id));
  }

  private async purgeExpiredDeletedTargetsInTransaction(tx: Prisma.TransactionClient, now: Date, scopedCaseIds?: string[]): Promise<number> {
    const ninetyDaysAgo = new Date(now.getTime() - 90 * 86_400_000);
    const oneHundredEightyDaysAgo = new Date(now.getTime() - 180 * 86_400_000);
    const cases = await tx.moderationCase.findMany({ where: { ...(scopedCaseIds ? { id: { in: scopedCaseIds } } : {}), OR: [
      { targetDeletedAt: { lte: oneHundredEightyDaysAgo } },
      { decisions: { some: { decidedAt: { lte: ninetyDaysAgo } } } },
      { targetDeletedAt: null, status: { in: ['REPORTED', 'UNDER_REVIEW'] },
        decisions: { none: {} }, createdAt: { lte: ninetyDaysAgo } },
    ] }, select: { id: true }, take: 500 });
    if (!cases.length) return 0;
    const ids: string[] = [];
    for (const item of cases) {
      const locked = await tx.$queryRaw<{ id: string }[]>`SELECT id FROM moderation_case WHERE id = ${item.id}::uuid FOR UPDATE SKIP LOCKED`;
      if (locked.length) ids.push(item.id);
    }
    if (!ids.length) return 0;
    await tx.moderationDecision.deleteMany({ where: { caseId: { in: ids } } });
    const removed = await tx.moderationCase.deleteMany({ where: { id: { in: ids } } });
    return removed.count;
  }

  async ownReportStatus(actor: AuthorizedAccountActor, caseId: string): Promise<{ id: string; status: string; targetKind: string }> {
    if (!uuid.test(caseId)) throw new ModerationError('CASE_UNAVAILABLE');
    return this.prisma.$transaction(async (tx) => {
      await this.accountAccess.requireActive(tx, actor);
      const row = await tx.moderationCase.findFirst({ where: { id: caseId, reporterAccountId: actor.accountId, caseKind: 'REPORT' },
        select: { id: true, status: true, targetKind: true } });
      if (!row) throw new ModerationError('CASE_UNAVAILABLE');
      return row;
    });
  }

  // Internal report intake. U15 HTTP remains closed while Community Rules and B8 are pending.
  async submitReport(actor: AuthorizedAccountActor, environmentId: string, contextVersion: bigint,
    intent: ReportIntent): Promise<{ id: string; status: string; subjectAccountId: string }> {
    if (!['POST', 'COMMENT'].includes(intent.targetKind) || !uuid.test(intent.targetId) || !uuid.test(intent.targetRevisionId) ||
        !uuid.test(intent.submissionKey) || !Number.isInteger(intent.targetVersion) || intent.targetVersion < 1 ||
        !reportReasons.has(intent.reasonCode)) throw new ModerationError('REPORT_INVALID');
    return this.prisma.$transaction(async (tx) => {
      await this.access.requireEligibleInTransaction(tx, actor, environmentId, contextVersion);
      const key = intent.submissionKey.toLowerCase();
      const prior = await tx.moderationCase.findUnique({ where: { reporterAccountId_submissionKey: {
        reporterAccountId: actor.accountId, submissionKey: key } } });
      if (prior) {
        if (!prior.targetDeletedAt && prior.status !== 'CLOSED' && prior.createdAt.getTime() <= Date.now() - 90 * 86_400_000)
          throw new ModerationError('CASE_EXPIRED');
        if (prior.targetKind !== intent.targetKind || prior.targetId !== intent.targetId || prior.targetVersion !== intent.targetVersion ||
            prior.targetRevisionId !== intent.targetRevisionId || prior.reasonCode !== intent.reasonCode)
          throw new ModerationError('SUBMISSION_CONFLICT');
        return { id: prior.id, status: prior.status, subjectAccountId: prior.subjectAccountId };
      }
      let subject: { accountId: string; environmentId: string };
      if (intent.targetKind === 'POST') await tx.$queryRaw`SELECT id FROM community_post WHERE id = ${intent.targetId}::uuid FOR KEY SHARE`;
      else await tx.$queryRaw`SELECT id FROM community_comment WHERE id = ${intent.targetId}::uuid FOR KEY SHARE`;
      try { subject = await this.community.reportableTargetInTransaction(tx, intent.targetKind, intent.targetId,
        intent.targetVersion, intent.targetRevisionId, actor.accountId, environmentId); }
      catch (error) { if (error instanceof CommunityError) throw new ModerationError('REPORT_TARGET_INVALID'); throw error; }
      const row = await tx.moderationCase.create({ data: { caseKind: 'REPORT', reporterAccountId: actor.accountId,
        subjectAccountId: subject.accountId, subjectEnvironmentId: subject.environmentId, targetKind: intent.targetKind,
        targetId: intent.targetId, targetRevisionId: intent.targetRevisionId, targetVersion: intent.targetVersion,
        submissionKey: key, reasonCode: intent.reasonCode, status: 'REPORTED' } });
      return { id: row.id, status: 'REPORTED' as const, subjectAccountId: row.subjectAccountId };
    });
  }

  // Internal intake only. No staff/public HTTP route is registered.
  async openReview(kind: ReviewKind, targetId: string, revisionId: string): Promise<{ id: string; version: number }> {
    if (!['POST', 'COMMENT', 'PROFILE_NAME'].includes(kind) || !uuid.test(targetId) || !uuid.test(revisionId)) throw new ModerationError('TARGET_UNAVAILABLE');
    return this.prisma.$transaction(async (tx) => {
      if (kind === 'POST') await tx.$queryRaw`SELECT id FROM community_post WHERE id = ${targetId}::uuid FOR KEY SHARE`;
      if (kind === 'COMMENT') await tx.$queryRaw`SELECT id FROM community_comment WHERE id = ${targetId}::uuid FOR KEY SHARE`;
      const target = kind === 'PROFILE_NAME'
        ? { ...(await this.profile.reviewNameTargetInTransaction(tx, targetId, revisionId)), environmentId: null }
        : await this.community.reviewTargetInTransaction(tx, kind, targetId, revisionId);
      const prior = await tx.moderationCase.findFirst({ where: { caseKind: 'REVIEW', targetKind: kind, targetRevisionId: revisionId } });
      if (prior) {
        if (!prior.targetDeletedAt && prior.status !== 'CLOSED' && prior.createdAt.getTime() <= Date.now() - 90 * 86_400_000)
          throw new ModerationError('CASE_EXPIRED');
        return { id: prior.id, version: prior.version };
      }
      const row = await tx.moderationCase.create({ data: { caseKind: 'REVIEW', subjectAccountId: target.accountId,
        subjectEnvironmentId: target.environmentId, targetKind: kind, targetId,
        targetRevisionId: revisionId, targetVersion: target.version, reasonCode: 'SCREENING', status: 'UNDER_REVIEW' } });
      return { id: row.id, version: row.version };
    });
  }

  async decide(caseId: string, expectedVersion: number, action: DecisionAction, reasonCode: string, proof: string): Promise<{ actionKind: DecisionAction; reviewerRef: string; caseVersion: number }> {
    if (!uuid.test(caseId) || !Number.isInteger(expectedVersion) || expectedVersion < 1 ||
        !['ACCEPT_REVISION', 'REJECT_REVISION', 'HIDE_CONTENT'].includes(action) || !reasonCode?.trim() || reasonCode.length > 100)
      throw new ModerationError('DECISION_INVALID');
    return this.prisma.$transaction(async (tx) => {
      const locked = await tx.$queryRaw<{ id: string }[]>`SELECT id FROM moderation_case WHERE id = ${caseId}::uuid FOR UPDATE`;
      if (locked.length !== 1) throw new ModerationError('CASE_UNAVAILABLE');
      const row = await tx.moderationCase.findUniqueOrThrow({ where: { id: caseId } });
      if (row.targetKind === 'ACCOUNT') throw new ModerationError('DECISION_INVALID');
      if (row.status === 'CLOSED' || row.status === 'TARGET_DELETED') throw new ModerationError('CASE_CLOSED');
      if (!row.targetDeletedAt && row.createdAt.getTime() <= Date.now() - 90 * 86_400_000)
        throw new ModerationError('CASE_EXPIRED');
      if (row.version !== expectedVersion) throw new ModerationError('VERSION_CONFLICT');
      if ((row.caseKind === 'REVIEW' && action === 'HIDE_CONTENT') || (row.caseKind === 'REPORT' && action !== 'HIDE_CONTENT'))
        throw new ModerationError('DECISION_INVALID');
      const scope = row.targetKind === 'PROFILE_NAME' ? 'PROFILE' : 'CONTENT';
      const reviewer = await this.authority.authorize(proof, scope);
      if (!reviewer || !reviewer.reviewerRef || !reviewer.authorityRef || reviewer.reviewerRef === row.subjectAccountId)
        throw new ModerationError('STAFF_UNAUTHORIZED');
      if (row.caseKind === 'REVIEW') {
        if (!row.targetRevisionId || row.targetVersion === null) throw new ModerationError('CASE_INVALID');
        if (row.targetKind === 'PROFILE_NAME') {
          const target = await this.profile.reviewNameTargetInTransaction(tx, row.targetId, row.targetRevisionId);
          if (target.accountId !== row.subjectAccountId || row.subjectEnvironmentId) throw new ModerationError('CASE_INVALID');
          await this.profile.applyNameDecisionInTransaction(tx, row.targetId, row.targetRevisionId, row.targetVersion, action === 'ACCEPT_REVISION');
        } else {
          const target = await this.community.reviewTargetInTransaction(tx, row.targetKind as 'POST' | 'COMMENT', row.targetId, row.targetRevisionId);
          if (target.accountId !== row.subjectAccountId || target.environmentId !== row.subjectEnvironmentId) throw new ModerationError('CASE_INVALID');
          await this.community.applyRevisionDecisionInTransaction(tx, row.targetKind as 'POST' | 'COMMENT', row.targetId,
            row.targetRevisionId, row.targetVersion, action === 'ACCEPT_REVISION');
        }
      } else {
        if (row.targetVersion === null || !row.targetRevisionId || !row.subjectEnvironmentId || row.targetKind === 'PROFILE_NAME') throw new ModerationError('CASE_INVALID');
        await this.community.hideReportedContentInTransaction(tx, row.targetKind as 'POST' | 'COMMENT', row.targetId,
          row.targetRevisionId, row.targetVersion, row.subjectAccountId, row.subjectEnvironmentId);
      }
      await tx.moderationDecision.create({ data: { caseId, reviewerRef: reviewer.reviewerRef, authorityRef: reviewer.authorityRef,
        actionKind: action, reasonCode: reasonCode.trim(), contentRevisionId: action !== 'HIDE_CONTENT' && row.targetKind !== 'PROFILE_NAME' ? row.targetRevisionId : null,
        profileNameRevisionId: action !== 'HIDE_CONTENT' && row.targetKind === 'PROFILE_NAME' ? row.targetRevisionId : null } });
      const updated = await tx.moderationCase.update({ where: { id: caseId }, data: { status: 'CLOSED', closedAt: new Date(), version: { increment: 1 } } });
      return { actionKind: action, reviewerRef: reviewer.reviewerRef, caseVersion: updated.version };
    });
  }
}
