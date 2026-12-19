import { Module } from '@nestjs/common';
import { PersistenceModule } from '../../platform/persistence/persistence.module';
import { IdentityAccessModule } from '../identity-access/identity-access.module';
import { CommunityModule } from '../community/community.module';
import { ProfileModule } from '../profile/profile.module';
import { MODERATION_AUTHORITY, denyAllModerationAuthority } from './moderation-authority';
import { ModerationService } from './moderation.service';

@Module({ imports: [PersistenceModule, IdentityAccessModule, CommunityModule, ProfileModule],
  providers: [ModerationService, { provide: MODERATION_AUTHORITY, useValue: denyAllModerationAuthority }],
  exports: [ModerationService] })
export class ModerationModule {}
