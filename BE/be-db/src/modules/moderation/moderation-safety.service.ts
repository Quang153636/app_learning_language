import {
  createHash,
  createHmac,
  randomBytes,
  timingSafeEqual,
} from 'node:crypto';
import { PrismaService } from '../../platform/persistence/prisma.service';
import { CommunityContentService } from '../community/community-content.service';
import { CommunityAccessService } from '../community/community-access.service';
import { AccountAccessService } from '../identity-access/account-access.service';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';
import { ModerationError } from './moderation.error';

const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/iu;
const reasons = new Set([
  'HARASSMENT',
  'SEXUAL_EXPLOITATION',
  'CHILD_SAFETY',
  'PRIVACY',
  'SPAM',
  'INTELLECTUAL_PROPERTY',
  'OTHER',
]);
const digest = (value: string, environmentId: string, contextVersion: bigint) =>
  createHash('sha256')
    .update([value, environmentId, contextVersion].join(':'))
    .digest('hex');
export interface ReferencedReport {
  reference: string;
  targetKind: 'ACCOUNT' | 'POST' | 'COMMENT';
  targetAccountId: string;
  reasonCode: string;
  submissionKey: string;
}

// Isolated harness only. No provider or controller registers this in runtime.
export class ModerationSafetyService {
  constructor(
    private readonly db: PrismaService,
    private readonly content: CommunityContentService,
    private readonly access: CommunityAccessService,
    private readonly accounts: AccountAccessService,
    private readonly now: () => Date = () => new Date(),
  ) {}

  async issue(
    actor: AuthorizedAccountActor,
    environmentId: string,
    contextVersion: bigint,
    kind: 'POST' | 'COMMENT',
    targetId: string,
    version: number,
    revisionId: string,
  ) {
    if (
      !actor.sessionId ||
      !['POST', 'COMMENT'].includes(kind) ||
      !uuid.test(targetId) ||
      !uuid.test(revisionId) ||
      !Number.isSafeInteger(version) ||
      version < 1
    )
      throw new ModerationError('REPORT_TARGET_INVALID');
    return this.db.$transaction(async (tx) => {
      await this.access.requireEligibleInTransaction(
        tx,
        actor,
        environmentId,
        contextVersion,
      );
      const subject = await this.content.reportableTargetInTransaction(
        tx,
        kind,
        targetId,
        version,
        revisionId,
        actor.accountId,
        environmentId,
      );
      if (subject.accountId === actor.accountId)
        throw new ModerationError('REPORT_TARGET_INVALID');
      const token = randomBytes(32).toString('hex');
      const createdAt = this.now();
      const expiresAt = new Date(createdAt.getTime() + 86400000);
      await tx.moderationReportReference.create({
        data: {
          digest: digest(token, environmentId, contextVersion),
          reporterAccountId: actor.accountId,
          subjectAccountId: subject.accountId,
          environmentId: subject.environmentId,
          targetKind: kind,
          targetId,
          revisionId,
          targetVersion: version,
          createdAt,
          expiresAt,
        },
      });
      return { reference: token, expiresAt: expiresAt.toISOString() };
    });
  }

  async report(
    actor: AuthorizedAccountActor,
    environmentId: string,
    contextVersion: bigint,
    intent: ReferencedReport,
  ) {
    if (
      !actor.sessionId ||
      !/^[0-9a-f]{64}$/u.test(intent.reference) ||
      !uuid.test(intent.targetAccountId) ||
      !uuid.test(intent.submissionKey) ||
      !reasons.has(intent.reasonCode) ||
      !['ACCOUNT', 'POST', 'COMMENT'].includes(intent.targetKind)
    )
      throw new ModerationError('REPORT_INVALID');
    return this.db.$transaction(async (tx) => {
      await this.access.requireEligibleInTransaction(
        tx,
        actor,
        environmentId,
        contextVersion,
      );
      const ref = await tx.moderationReportReference.findUnique({
        where: {
          digest: digest(intent.reference, environmentId, contextVersion),
        },
      });
      if (
        !ref ||
        ref.reporterAccountId !== actor.accountId ||
        ref.subjectAccountId !== intent.targetAccountId ||
        ref.expiresAt <= this.now() ||
        (intent.targetKind !== 'ACCOUNT' &&
          intent.targetKind !== ref.targetKind)
      )
        throw new ModerationError('REFERENCE_INVALID');
      // Recheck live ownership and exact accepted revision; block/hide may change visibility, deletion may not.
      await this.content.referencedTargetInTransaction(
        tx,
        ref.targetKind as 'POST' | 'COMMENT',
        ref.targetId,
        ref.revisionId,
        ref.subjectAccountId,
        ref.environmentId,
      );
      await this.accounts.requireActive(tx, actor);
      if (ref.expiresAt <= this.now())
        throw new ModerationError('REFERENCE_INVALID');
      const targetId =
        intent.targetKind === 'ACCOUNT' ? ref.subjectAccountId : ref.targetId;
      const key = intent.submissionKey.toLowerCase();
      const prior = await tx.moderationCase.findUnique({
        where: {
          reporterAccountId_submissionKey: {
            reporterAccountId: actor.accountId,
            submissionKey: key,
          },
        },
      });
      if (prior) {
        if (
          prior.targetKind !== intent.targetKind ||
          prior.targetId !== targetId ||
          prior.targetVersion !== ref.targetVersion ||
          prior.targetRevisionId !== ref.revisionId ||
          prior.reasonCode !== intent.reasonCode
        )
          throw new ModerationError('SUBMISSION_CONFLICT');
        return { id: prior.id, status: prior.status };
      }
      const row = await tx.moderationCase.create({
        data: {
          caseKind: 'REPORT',
          reporterAccountId: actor.accountId,
          subjectAccountId: ref.subjectAccountId,
          subjectEnvironmentId: ref.environmentId,
          targetKind: intent.targetKind,
          targetId,
          targetRevisionId: ref.revisionId,
          targetVersion: ref.targetVersion,
          submissionKey: key,
          reasonCode: intent.reasonCode,
          status: 'REPORTED',
          createdAt: this.now(),
        },
      });
      return { id: row.id, status: row.status };
    });
  }

  // Process-local key: a harness restart invalidates all outstanding cursors.
  private readonly cursorKey = randomBytes(32);

  async ownCases(
    actor: AuthorizedAccountActor,
    limit: number,
    cursor?: string,
  ) {
    if (!actor.sessionId || !Number.isInteger(limit) || limit < 1 || limit > 50)
      throw new ModerationError('CURSOR_INVALID');
    const sign = (payload: string) =>
      createHmac('sha256', this.cursorKey)
        .update([actor.accountId, limit, payload].join(':'))
        .digest('base64url');
    let before: string | null = null;
    if (cursor !== undefined) {
      const [payload, mac, ...rest] = cursor.split('.');
      if (
        !payload ||
        !mac ||
        rest.length ||
        !/^[A-Za-z0-9_-]{43}$/.test(mac) ||
        !timingSafeEqual(Buffer.from(mac), Buffer.from(sign(payload)))
      )
        throw new ModerationError('CURSOR_INVALID');
      before = Buffer.from(payload, 'base64url').toString('ascii');
    }
    return this.db.$transaction(async (tx) => {
      await this.accounts.requireActive(tx, actor);
      const now = this.now();
      const cutoff = new Date(now.getTime() - 90 * 86400000);
      const deletionCutoff = new Date(now.getTime() - 180 * 86400000);
      const rows = await tx.$queryRaw<
        Array<{ id: string; status: string; kind: string; position: string }>
      >`
        WITH own AS (
          SELECT c.id,c.status,'REPORT' AS kind,c.created_at FROM moderation_case c
          LEFT JOIN moderation_decision d ON d.case_id=c.id
          WHERE c.reporter_account_id=${actor.accountId}::uuid AND c.case_kind='REPORT'
            AND (c.target_deleted_at IS NULL OR c.target_deleted_at>${deletionCutoff})
            AND (d.decided_at>${cutoff} OR (d.id IS NULL AND (c.target_deleted_at IS NOT NULL OR c.created_at>${cutoff})))
          UNION ALL
          SELECT a.id,a.status,'APPEAL',a.created_at FROM moderation_appeal a
          JOIN moderation_decision d ON d.id=a.decision_id
          JOIN moderation_case c ON c.id=d.case_id
          WHERE a.applicant_id=${actor.accountId}::uuid AND c.subject_account_id=a.applicant_id
            AND c.target_deleted_at IS NULL AND d.decided_at>${cutoff}
        ), keyed AS (
          SELECT id,status,kind,(to_char(created_at AT TIME ZONE 'UTC','YYYYMMDDHH24MISSUS') || id::text || kind) COLLATE "C" AS position FROM own
        )
        SELECT * FROM keyed WHERE (${before}::text IS NULL OR position < ${before}::text)
        ORDER BY position DESC LIMIT ${limit + 1}
      `;
      const items = rows
        .slice(0, limit)
        .map(({ id, status, kind }) => ({ id, status, kind }));
      if (rows.length <= limit) return { items, nextCursor: null };
      const payload = Buffer.from(rows[limit - 1].position).toString(
        'base64url',
      );
      return { items, nextCursor: payload + '.' + sign(payload) };
    });
  }

  async purgeExpired(): Promise<number> {
    return (
      await this.db.moderationReportReference.deleteMany({
        where: { expiresAt: { lte: this.now() } },
      })
    ).count;
  }
}
