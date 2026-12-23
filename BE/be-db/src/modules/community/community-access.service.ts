import { Injectable, Inject } from '@nestjs/common';
import type { Prisma } from '../../platform/persistence/generated/client';
import { PrismaService } from '../../platform/persistence/prisma.service';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';
import { EnvironmentService } from '../learning-environment/environment.service';
import { ProfileService } from '../profile/profile.service';
import { communityEligibility } from './community-access.policy';
import { CommunityError } from './community.error';

export const COMMUNITY_RULES = 'COMMUNITY_RULES';
export interface CommunityRulesPublication { currentVersion(accountId: string, tx: Prisma.TransactionClient): string | null | Promise<string | null> }
export const unpublishedCommunityRules: CommunityRulesPublication = { currentVersion: () => null };

@Injectable()
export class CommunityAccessService {
  constructor(private readonly prisma: PrismaService, private readonly environments: EnvironmentService, private readonly profile: ProfileService,
    @Inject(COMMUNITY_RULES) private readonly rules: CommunityRulesPublication) {}

  async requireEligible(actor: AuthorizedAccountActor, environmentId: string, contextVersion: bigint): Promise<void> {
    return this.prisma.$transaction((tx) => this.requireEligibleInTransaction(tx, actor, environmentId, contextVersion));
  }

  // Re-evaluate stored engagement against the current policy without treating an old session as live.
  async isEligibleContributorInTransaction(tx: Prisma.TransactionClient, accountId: string): Promise<boolean> {
    const currentRulesVersion = await this.rules.currentVersion(accountId, tx);
    if (!currentRulesVersion) return false;
    const facts = await this.profile.communityPolicyFactsInTransaction(tx, accountId);
    return facts.declaredAdult && facts.acceptedRulesVersion === currentRulesVersion;
  }

  async requireEligibleInTransaction(tx: Prisma.TransactionClient, actor: AuthorizedAccountActor,
    environmentId: string, contextVersion: bigint): Promise<void> {
    await this.environments.assertActiveContextInTransaction(tx, actor, environmentId, contextVersion);
    const facts = await this.profile.communityPolicyFactsInTransaction(tx, actor.accountId);
    if (!communityEligibility({ activeAccount: true, validSession: !!actor.sessionId,
      declaredAdult: facts.declaredAdult, currentRulesVersion: await this.rules.currentVersion(actor.accountId, tx),
      acceptedRulesVersion: facts.acceptedRulesVersion, activeContext: true }))
      throw new CommunityError('COMMUNITY_INELIGIBLE');
  }
}
