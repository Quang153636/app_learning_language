import type { Prisma } from '../../platform/persistence/generated/client';
import { Inject, Injectable } from '@nestjs/common';
import { PrismaService } from '../../platform/persistence/prisma.service';
import { AccountAccessService } from '../identity-access/account-access.service';
import { AccountAccessError } from '../identity-access/account-access.error';
import type { AuthorizedAccountActor } from '../identity-access/actor-context';
import { ProfileError } from './profile.error';

export interface PolicyText {
  version: string;
  text: string;
}
export interface PolicyBundle {
  terms: PolicyText;
  privacy: PolicyText;
  communityRules: PolicyText;
}
export interface PolicyPublication {
  current(): PolicyBundle | null;
  hasRegistrationEvidence(
    accountId: string,
    termsVersion: string,
    privacyVersion: string,
    tx: Prisma.TransactionClient,
  ): boolean | Promise<boolean>;
}
export const POLICY_PUBLICATION = 'POLICY_PUBLICATION';
export const unpublishedPolicies: PolicyPublication = {
  current: () => null,
  hasRegistrationEvidence: () => false,
};

function complete(bundle: PolicyBundle | null): bundle is PolicyBundle {
  return (
    !!bundle &&
    [bundle.terms, bundle.privacy, bundle.communityRules].every(
      (p) => p?.version?.trim() && p?.text?.trim(),
    )
  );
}

export async function eligibleRulesVersion(
  publication: PolicyPublication,
  accountId: string,
  tx: Prisma.TransactionClient,
) {
  const bundle = publication.current();
  return complete(bundle) &&
    (await publication.hasRegistrationEvidence(
      accountId,
      bundle.terms.version,
      bundle.privacy.version,
      tx,
    ))
    ? bundle.communityRules.version
    : null;
}

// Deliberately not registered in runtime modules until publication/consent gates pass.
@Injectable()
export class CommunityPolicyService {
  constructor(
    private readonly db: PrismaService,
    private readonly accounts: AccountAccessService,
    @Inject(POLICY_PUBLICATION) private readonly publication: PolicyPublication,
  ) {}

  read(): PolicyBundle {
    const bundle = this.publication.current();
    if (!complete(bundle)) throw new ProfileError('POLICY_UNAVAILABLE');
    return structuredClone(bundle);
  }

  async accept(
    actor: AuthorizedAccountActor,
    rulesVersion: string,
  ): Promise<{ id: string; rulesVersion: string; actedAt: string }> {
    if (!actor.sessionId) throw new AccountAccessError('SESSION_INVALID');
    return this.db.$transaction(async (tx) => {
      await this.accounts.requireActive(tx, actor);
      const bundle = this.read();
      const current = bundle.communityRules.version;
      if (rulesVersion !== current) throw new ProfileError('POLICY_CHANGED');
      if (
        !(await this.publication.hasRegistrationEvidence(
          actor.accountId,
          bundle.terms.version,
          bundle.privacy.version,
          tx,
        ))
      )
        throw new ProfileError('REGISTRATION_POLICY_REQUIRED');
      // The Account lock serializes concurrent acceptance and Account deletion.
      const last = await tx.profilePolicyAction.findFirst({
        where: { accountId: actor.accountId, policyKind: 'COMMUNITY_RULES' },
        orderBy: { id: 'desc' },
      });
      const row =
        last?.policyVersion === current && last.actionKind === 'ACCEPT'
          ? last
          : await tx.profilePolicyAction.create({
              data: {
                accountId: actor.accountId,
                policyKind: 'COMMUNITY_RULES',
                policyVersion: current,
                actionKind: 'ACCEPT',
              },
            });
      return {
        id: row.id.toString(),
        rulesVersion: row.policyVersion,
        actedAt: row.actedAt.toISOString(),
      };
    });
  }
}
