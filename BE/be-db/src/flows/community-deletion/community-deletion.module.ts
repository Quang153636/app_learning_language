import { Module } from '@nestjs/common';
import { PersistenceModule } from '../../platform/persistence/persistence.module';
import { CommunityModule } from '../../modules/community/community.module';
import { ModerationModule } from '../../modules/moderation/moderation.module';
import { NotificationModule } from '../../modules/notifications/notification.module';
import { CommunityDeletionFlow } from './community-deletion.flow';

@Module({ imports: [PersistenceModule, CommunityModule, ModerationModule, NotificationModule],
  providers: [CommunityDeletionFlow], exports: [CommunityDeletionFlow] })
export class CommunityDeletionModule {}
