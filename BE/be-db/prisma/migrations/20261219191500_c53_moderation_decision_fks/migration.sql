-- Exact decision revision references; retain reviewed custom accepted-target and audit constraints.
ALTER TABLE "moderation_decision" ADD CONSTRAINT "moderation_decision_content_revision_id_fkey" FOREIGN KEY ("content_revision_id") REFERENCES "community_content_revision"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE "moderation_decision" ADD CONSTRAINT "moderation_decision_profile_name_revision_id_fkey" FOREIGN KEY ("profile_name_revision_id") REFERENCES "profile_name_revision"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
