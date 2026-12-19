import { communityEligibility } from './community-access.policy';

describe('Community access policy', () => {
  it('requires an active session, adult declaration, current rules and live active context', () => {
    const base = { activeAccount: true, validSession: true, declaredAdult: true, currentRulesVersion: 'approved-v1', acceptedRulesVersion: 'approved-v1', activeContext: true };
    expect(communityEligibility(base)).toBe(true);
    for (const key of ['activeAccount', 'validSession', 'declaredAdult', 'activeContext'] as const)
      expect(communityEligibility({ ...base, [key]: false })).toBe(false);
    expect(communityEligibility({ ...base, currentRulesVersion: null })).toBe(false);
    expect(communityEligibility({ ...base, acceptedRulesVersion: 'old-v1' })).toBe(false);
  });
});
