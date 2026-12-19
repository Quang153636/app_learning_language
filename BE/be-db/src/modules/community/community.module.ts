import { Module } from '@nestjs/common';
import { PersistenceModule } from '../../platform/persistence/persistence.module';
import { IdentityAccessModule } from '../identity-access/identity-access.module';
import { LearningEnvironmentModule } from '../learning-environment/learning-environment.module';
import { ProfileModule } from '../profile/profile.module';
import { COMMUNITY_RULES, CommunityAccessService, unpublishedCommunityRules } from './community-access.service';
import { CommunityBlockController } from './community-block.controller';
import { CommunityBlockService } from './community-block.service';
import { CommunityContentService } from './community-content.service';
import { CommunityFeedService } from './community-feed.service';

@Module({
  imports: [PersistenceModule, IdentityAccessModule, LearningEnvironmentModule, ProfileModule],
  controllers: [CommunityBlockController],
  providers: [CommunityAccessService, CommunityBlockService, CommunityContentService, CommunityFeedService,
    { provide: COMMUNITY_RULES, useValue: unpublishedCommunityRules }],
  exports: [CommunityAccessService, CommunityBlockService, CommunityContentService, CommunityFeedService],
})
export class CommunityModule {}
