export interface CommunityAccessFacts {
  activeAccount: boolean;
  validSession: boolean;
  declaredAdult: boolean;
  currentRulesVersion: string | null;
  acceptedRulesVersion: string | null;
  activeContext: boolean;
}

export function communityEligibility(facts: CommunityAccessFacts): boolean {
  return facts.activeAccount && facts.validSession && facts.declaredAdult && facts.activeContext &&
    !!facts.currentRulesVersion && facts.acceptedRulesVersion === facts.currentRulesVersion;
}
