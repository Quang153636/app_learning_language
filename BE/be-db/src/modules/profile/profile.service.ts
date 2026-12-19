import { Injectable } from '@nestjs/common';
import type { Account, Prisma, Profile } from '../../platform/persistence/generated/client';
import { PrismaService } from '../../platform/persistence/prisma.service';
import { AccountAccessService } from '../identity-access/account-access.service';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';
import { EnvironmentService } from '../learning-environment/environment.service';
import { ProgressOverviewService } from '../progress/progress-overview.service';
import { LibraryService } from '../library/library.service';
import { normalizeDisplayName } from './domain/display-name';
import { ProfileError } from './profile.error';

export interface PrivateProfile {
  accountId: string; displayName: string; contactEmail: string; version: number;
  ageEligibility: string; ageDeclaredAt: string | null; communityEligible: false;
  avatar: null; pendingNameRevision: { id: string; proposedName: string; status: 'PENDING' } | null;
  totalXp: number; totalSavedWords: number;
  environments: { id: string; language: string; active: boolean; xp: number; savedWords: number }[];
}
export interface ProfileRevisionView { id: string; proposedName: string; status: 'PENDING'; profileVersion: number }
export interface AgeDeclarationView { ageEligibility: 'UNDER_18' | 'DECLARED_ADULT'; communityEligible: false; version: number; declaredAt: string }

@Injectable()
export class ProfileService {
  constructor(private readonly prisma: PrismaService, private readonly access: AccountAccessService,
    private readonly environments: EnvironmentService, private readonly progress: ProgressOverviewService,
    private readonly library: LibraryService) {}

  async removeAccountInTransaction(tx: Prisma.TransactionClient, accountId: string): Promise<void> {
    await tx.profile.updateMany({ where: { accountId }, data: { acceptedNameRevisionId: null } });
    await tx.profileNameRevision.deleteMany({ where: { accountId } });
    await tx.profilePolicyAction.deleteMany({ where: { accountId } });
    await tx.profile.deleteMany({ where: { accountId } });
  }

  async communityPolicyFactsInTransaction(tx: Prisma.TransactionClient, accountId: string): Promise<{ declaredAdult: boolean; acceptedRulesVersion: string | null }> {
    const profile = await tx.profile.findUnique({ where: { accountId }, select: { ageEligibility: true } });
    const lastAction = await tx.profilePolicyAction.findFirst({ where: { accountId, policyKind: 'COMMUNITY_RULES' }, orderBy: { id: 'desc' } });
    return { declaredAdult: profile?.ageEligibility === 'DECLARED_ADULT',
      acceptedRulesVersion: lastAction?.actionKind === 'ACCEPT' ? lastAction.policyVersion : null };
  }

  async reviewNameTargetInTransaction(tx: Prisma.TransactionClient, accountId: string, revisionId: string): Promise<{ accountId: string; version: number }> {
    const profile = await tx.profile.findUnique({ where: { accountId } });
    const revision = await tx.profileNameRevision.findUnique({ where: { id: revisionId } });
    if (!profile || !revision || revision.accountId !== accountId || revision.status !== 'PENDING' ||
        !await this.access.isActiveAccountInTransaction(tx, accountId)) throw new ProfileError('REVISION_SUPERSEDED');
    return { accountId, version: profile.version };
  }

  async applyNameDecisionInTransaction(tx: Prisma.TransactionClient, accountId: string, revisionId: string,
    expectedVersion: number, accepted: boolean): Promise<void> {
    const target = await this.reviewNameTargetInTransaction(tx, accountId, revisionId);
    if (target.version !== expectedVersion) throw new ProfileError('REVISION_SUPERSEDED');
    const revision = await tx.profileNameRevision.findUniqueOrThrow({ where: { id: revisionId } });
    await tx.profile.update({ where: { accountId }, data: accepted
      ? { displayName: revision.proposedName, acceptedNameRevisionId: revisionId, version: { increment: 1 } }
      : { version: { increment: 1 } } });
    await tx.profileNameRevision.update({ where: { id: revisionId }, data: { status: accepted ? 'ACCEPTED' : 'REJECTED', decidedAt: new Date() } });
  }

  async readPrivate(actor: AuthorizedAccountActor): Promise<PrivateProfile> {
    const base = await this.prisma.$transaction(async (tx) => {
      await this.access.requireActive(tx, actor);
      const account = await tx.account.findUniqueOrThrow({ where: { id: actor.accountId } });
      const profile = await tx.profile.findUnique({ where: { accountId: actor.accountId } });
      const pending = await tx.profileNameRevision.findFirst({ where: { accountId: actor.accountId, status: 'PENDING' } });
      return { account, profile, pending };
    });
    const name = base.profile?.displayName ?? base.account.displayName;
    if (!name) throw new ProfileError('PROFILE_INCOMPLETE');
    const [environments, xp, saved] = await Promise.all([
      this.environments.listOwned(actor), this.progress.accountXpByEnvironment(actor), this.library.countSavedItemsByEnvironment(actor),
    ]);
    const rows = environments.map((item) => ({ id: item.id, language: item.language, active: item.active,
      xp: xp.get(item.id) ?? 0, savedWords: saved.get(item.id) ?? 0 }));
    return {
      accountId: actor.accountId, displayName: name, contactEmail: base.account.contactEmail, version: base.profile?.version ?? 1,
      ageEligibility: base.profile?.ageEligibility ?? 'UNKNOWN', ageDeclaredAt: base.profile?.ageDeclaredAt?.toISOString() ?? null,
      communityEligible: false, avatar: null,
      pendingNameRevision: base.pending ? { id: base.pending.id, proposedName: base.pending.proposedName, status: 'PENDING' } : null,
      totalXp: rows.reduce((sum, row) => sum + row.xp, 0), totalSavedWords: rows.reduce((sum, row) => sum + row.savedWords, 0),
      environments: rows,
    };
  }

  // Internal projection only. Community must add eligibility, block and visibility checks before M02 exists.
  async acceptedAttribution(accountId: string): Promise<{ accountId: string; displayName: string; avatar: null } | null> {
    return this.acceptedAttributionInTransaction(this.prisma, accountId);
  }

  async acceptedAttributionInTransaction(tx: Prisma.TransactionClient, accountId: string): Promise<{ accountId: string; displayName: string; avatar: null } | null> {
    const account = await tx.account.findUnique({ where: { id: accountId }, include: { profile: true } });
    if (!account || account.status !== 'ACTIVE' || account.inaccessibleAt) return null;
    const name = account.profile?.displayName ?? account.displayName;
    return name ? { accountId, displayName: name, avatar: null } : null;
  }

  async submitName(actor: AuthorizedAccountActor, expectedVersion: number, proposedName: string): Promise<ProfileRevisionView> {
    let name: string;
    try { name = normalizeDisplayName(proposedName); } catch { throw new ProfileError('NAME_INVALID'); }
    return this.prisma.$transaction(async (tx) => {
      await this.access.requireActive(tx, actor);
      const account = await tx.account.findUniqueOrThrow({ where: { id: actor.accountId } });
      const profile = await this.ensureProfile(tx, account);
      if (profile.version !== expectedVersion) throw new ProfileError('VERSION_CONFLICT');
      if (profile.displayName === name) throw new ProfileError('NAME_UNCHANGED');
      if (await tx.profileNameRevision.findFirst({ where: { accountId: actor.accountId, status: 'PENDING' } })) throw new ProfileError('REVISION_PENDING');
      const latest = await tx.profileNameRevision.findFirst({ where: { accountId: actor.accountId }, orderBy: { revisionNo: 'desc' } });
      const revision = await tx.profileNameRevision.create({ data: { accountId: actor.accountId, revisionNo: (latest?.revisionNo ?? 0) + 1, proposedName: name, status: 'PENDING' } });
      const updated = await tx.profile.update({ where: { accountId: actor.accountId }, data: { version: { increment: 1 } } });
      return { id: revision.id, proposedName: revision.proposedName, status: 'PENDING', profileVersion: updated.version };
    });
  }

  async declareAge(actor: AuthorizedAccountActor, expectedVersion: number, declaration: 'UNDER_18' | 'DECLARED_ADULT'): Promise<AgeDeclarationView> {
    if (declaration !== 'UNDER_18' && declaration !== 'DECLARED_ADULT') throw new ProfileError('AGE_DECLARATION_INVALID');
    return this.prisma.$transaction(async (tx) => {
      await this.access.requireActive(tx, actor);
      const account = await tx.account.findUniqueOrThrow({ where: { id: actor.accountId } });
      const profile = await this.ensureProfile(tx, account);
      if (profile.version !== expectedVersion) throw new ProfileError('VERSION_CONFLICT');
      if (profile.ageEligibility === 'UNDER_18' && declaration === 'DECLARED_ADULT') throw new ProfileError('AGE_REVIEW_REQUIRED');
      if (profile.ageEligibility === declaration && profile.ageDeclaredAt) return this.ageView(profile as Profile & { ageEligibility: AgeDeclarationView['ageEligibility'] });
      const updated = await tx.profile.update({ where: { accountId: actor.accountId }, data: {
        ageEligibility: declaration, ageDeclaredAt: new Date(), version: { increment: 1 },
      } });
      return this.ageView(updated as Profile & { ageEligibility: AgeDeclarationView['ageEligibility'] });
    });
  }

  private ageView(row: Profile & { ageEligibility: AgeDeclarationView['ageEligibility'] }): AgeDeclarationView {
    return { ageEligibility: row.ageEligibility, communityEligible: false, version: row.version, declaredAt: row.ageDeclaredAt!.toISOString() };
  }

  private async ensureProfile(tx: Prisma.TransactionClient, account: Account): Promise<Profile> {
    const existing = await tx.profile.findUnique({ where: { accountId: account.id } });
    if (existing) return existing;
    if (!account.displayName) throw new ProfileError('PROFILE_INCOMPLETE');
    return tx.profile.create({ data: { accountId: account.id, displayName: account.displayName, ageEligibility: 'UNKNOWN' } });
  }
}
