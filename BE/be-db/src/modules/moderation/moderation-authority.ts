export interface AuthorizedReviewer { reviewerRef: string; authorityRef: string }
export interface ModerationAuthority {
  authorize(proof: string, scope: 'CONTENT' | 'PROFILE'): Promise<AuthorizedReviewer | null>;
}
export const MODERATION_AUTHORITY = 'MODERATION_AUTHORITY';
// B8 staff identity, role and audit source are not approved for runtime yet.
export const denyAllModerationAuthority: ModerationAuthority = { authorize: async () => null };
