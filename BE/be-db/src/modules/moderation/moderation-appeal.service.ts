import { PrismaService } from '../../platform/persistence/prisma.service';
import { AccountAccessService } from '../identity-access/account-access.service';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';
import type { ModerationAuthority } from './moderation-authority';
import { ModerationError } from './moderation.error';

const uuid = /^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$/iu;

// Test-harness intake/independent review only; no runtime provider or restoration authority.
export class ModerationAppealService {
  constructor(
    private readonly db: PrismaService,
    private readonly accounts: AccountAccessService,
    private readonly authority: ModerationAuthority,
    private readonly now: () => Date,
    private readonly appealDays: number,
  ) {
    if (!Number.isInteger(appealDays) || appealDays < 1 || appealDays > 90)
      throw new Error('APPEAL_CONFIGURATION_INVALID');
  }
  async open(
    actor: AuthorizedAccountActor,
    decisionId: bigint,
    reasonCode: string,
  ) {
    if (
      !actor.sessionId ||
      decisionId < 1n ||
      !['WRONG_TARGET', 'WRONG_CONTEXT', 'NEW_EVIDENCE'].includes(reasonCode)
    )
      throw new ModerationError('APPEAL_NOT_ALLOWED');
    return this.db.$transaction(async (tx) => {
      await this.accounts.requireActive(tx, actor);
      await tx.$queryRaw`SELECT c.id FROM moderation_case c JOIN moderation_decision d ON c.id = d.case_id
        WHERE d.id = ${decisionId} FOR UPDATE OF c`;
      const decision = await tx.moderationDecision.findUnique({
        where: { id: decisionId },
        include: { case: true },
      });
      if (
        !decision ||
        !['HIDE_CONTENT', 'REJECT_REVISION'].includes(decision.actionKind) ||
        decision.case.subjectAccountId !== actor.accountId ||
        decision.case.targetDeletedAt ||
        decision.case.status !== 'CLOSED'
      )
        throw new ModerationError('APPEAL_NOT_ALLOWED');
      if (
        this.now().getTime() >=
        decision.decidedAt.getTime() + this.appealDays * 86400000
      )
        throw new ModerationError('APPEAL_EXPIRED');
      const prior = await tx.moderationAppeal.findFirst({
        where: { decisionId, status: { in: ['OPEN', 'REVIEW_REQUIRED'] } },
      });
      if (prior) {
        if (
          prior.applicantId !== actor.accountId ||
          prior.reasonCode !== reasonCode
        )
          throw new ModerationError('SUBMISSION_CONFLICT');
        return { id: prior.id, status: prior.status };
      }
      const row = await tx.moderationAppeal.create({
        data: {
          decisionId,
          applicantId: actor.accountId,
          reasonCode,
          createdAt: this.now(),
        },
      });
      return { id: row.id, status: row.status };
    });
  }
  async ownAppealStatus(actor: AuthorizedAccountActor, appealId: string) {
    if (!actor.sessionId || !uuid.test(appealId))
      throw new ModerationError('CASE_UNAVAILABLE');
    return this.db.$transaction(async (tx) => {
      await this.accounts.requireActive(tx, actor);
      const row = await tx.moderationAppeal.findFirst({
        where: {
          id: appealId,
          applicantId: actor.accountId,
          decision: {
            decidedAt: { gt: new Date(this.now().getTime() - 90 * 86400000) },
            case: { subjectAccountId: actor.accountId, targetDeletedAt: null },
          },
        },
        select: { id: true, status: true },
      });
      if (!row) throw new ModerationError('CASE_UNAVAILABLE');
      return row;
    });
  }

  async review(appealId: string, proof: string) {
    if (!uuid.test(appealId)) throw new ModerationError('CASE_UNAVAILABLE');
    return this.db.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT c.id FROM moderation_case c JOIN moderation_decision d ON c.id = d.case_id
        JOIN moderation_appeal a ON a.decision_id = d.id WHERE a.id = ${appealId}::uuid FOR UPDATE OF c`;
      const appeal = await tx.moderationAppeal.findUnique({
        where: { id: appealId },
        include: { decision: { include: { case: true } } },
      });
      if (
        !appeal ||
        appeal.status !== 'OPEN' ||
        appeal.decision.case.targetDeletedAt
      )
        throw new ModerationError('CASE_CLOSED');
      if (
        this.now().getTime() >=
        appeal.decision.decidedAt.getTime() + 90 * 86400000
      )
        throw new ModerationError('CASE_EXPIRED');
      const owner = appeal.decision.case;
      const reviewer = await this.authority.authorize(
        proof,
        owner.targetKind === 'PROFILE_NAME' ? 'PROFILE' : 'CONTENT',
      );
      if (
        !reviewer?.reviewerRef ||
        !reviewer.authorityRef ||
        [
          appeal.applicantId,
          owner.subjectAccountId,
          owner.reporterAccountId,
          appeal.decision.reviewerRef,
        ].includes(reviewer.reviewerRef)
      )
        throw new ModerationError('STAFF_UNAUTHORIZED');
      if (
        !(await this.accounts.isActiveAccountInTransaction(
          tx,
          appeal.applicantId,
        ))
      )
        throw new ModerationError('APPEAL_NOT_ALLOWED');
      const row = await tx.moderationAppeal.update({
        where: { id: appeal.id },
        data: {
          status: 'REVIEW_REQUIRED',
          reviewedAt: this.now(),
          reviewerRef: reviewer.reviewerRef,
          authorityRef: reviewer.authorityRef,
        },
      });
      return { id: row.id, status: row.status };
    });
  }
  async triage(caseId: string, proof: string, credibleThreat = false) {
    if (!uuid.test(caseId)) throw new ModerationError('CASE_UNAVAILABLE');
    const reviewer = await this.authority.authorize(proof, 'CONTENT');
    if (!reviewer?.reviewerRef || !reviewer.authorityRef)
      throw new ModerationError('STAFF_UNAUTHORIZED');
    return this.db.$transaction(async (tx) => {
      await tx.$queryRaw`SELECT id FROM moderation_case WHERE id = ${caseId}::uuid FOR UPDATE`;
      const row = await tx.moderationCase.findUnique({ where: { id: caseId } });
      if (
        !row ||
        row.caseKind !== 'REPORT' ||
        row.targetDeletedAt ||
        row.status === 'CLOSED'
      )
        throw new ModerationError('CASE_CLOSED');
      const now = this.now();
      if (now.getTime() >= row.createdAt.getTime() + 90 * 86400000)
        throw new ModerationError('CASE_EXPIRED');
      if (
        [row.subjectAccountId, row.reporterAccountId].includes(
          reviewer.reviewerRef,
        )
      )
        throw new ModerationError('STAFF_UNAUTHORIZED');
      const hours =
        credibleThreat || row.reasonCode === 'CHILD_SAFETY' ? 24 : 72;
      const dueAt = new Date(row.createdAt.getTime() + hours * 3600000);
      const prior = await tx.moderationTriage.findFirst({
        where: { caseId },
        orderBy: { dueAt: 'asc' },
      });
      const audit =
        prior && prior.dueAt <= dueAt
          ? prior
          : await tx.moderationTriage.create({
              data: {
                caseId,
                dueAt,
                triagedAt: now,
                reviewerRef: reviewer.reviewerRef,
                authorityRef: reviewer.authorityRef,
              },
            });
      return {
        id: row.id,
        dueAt: audit.dueAt.toISOString(),
        overdue: audit.triagedAt >= audit.dueAt,
      };
    });
  }
}
