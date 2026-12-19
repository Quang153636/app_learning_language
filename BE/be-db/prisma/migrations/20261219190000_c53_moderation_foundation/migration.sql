-- AlterTable
ALTER TABLE "community_comment" ADD COLUMN     "accepted_revision_id" UUID;

-- AlterTable
ALTER TABLE "community_post" ADD COLUMN     "accepted_revision_id" UUID;

-- AlterTable
ALTER TABLE "profile" ADD COLUMN     "accepted_name_revision_id" UUID;

-- CreateTable
CREATE TABLE "moderation_case" (
    "id" UUID NOT NULL,
    "case_kind" TEXT NOT NULL,
    "reporter_account_id" UUID,
    "subject_account_id" UUID NOT NULL,
    "subject_environment_id" UUID,
    "target_kind" TEXT NOT NULL,
    "target_id" UUID NOT NULL,
    "target_revision_id" UUID,
    "target_version" INTEGER,
    "submission_key" TEXT,
    "reason_code" TEXT NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'REPORTED',
    "parent_case_id" UUID,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "closed_at" TIMESTAMPTZ(6),
    "version" INTEGER NOT NULL DEFAULT 1,

    CONSTRAINT "moderation_case_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "moderation_decision" (
    "id" BIGSERIAL NOT NULL,
    "case_id" UUID NOT NULL,
    "reviewer_ref" TEXT NOT NULL,
    "authority_ref" TEXT NOT NULL,
    "action_kind" TEXT NOT NULL,
    "reason_code" TEXT NOT NULL,
    "content_revision_id" UUID,
    "profile_name_revision_id" UUID,
    "decided_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "moderation_decision_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "moderation_case_subject_account_id_status_created_at_idx" ON "moderation_case"("subject_account_id", "status", "created_at");

-- CreateIndex
CREATE UNIQUE INDEX "moderation_case_reporter_account_id_submission_key_key" ON "moderation_case"("reporter_account_id", "submission_key");

-- CreateIndex
CREATE INDEX "moderation_decision_case_id_decided_at_idx" ON "moderation_decision"("case_id", "decided_at");

-- AddForeignKey
ALTER TABLE "moderation_case" ADD CONSTRAINT "moderation_case_reporter_account_id_fkey" FOREIGN KEY ("reporter_account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "moderation_case" ADD CONSTRAINT "moderation_case_subject_account_id_fkey" FOREIGN KEY ("subject_account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "moderation_decision" ADD CONSTRAINT "moderation_decision_case_id_fkey" FOREIGN KEY ("case_id") REFERENCES "moderation_case"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- Accepted pointers must reference a revision of the same exact target/account.
CREATE UNIQUE INDEX "community_revision_id_post_id_key" ON "community_content_revision"("id", "post_id");
CREATE UNIQUE INDEX "community_revision_id_comment_id_key" ON "community_content_revision"("id", "comment_id");
CREATE UNIQUE INDEX "profile_name_revision_id_account_key" ON "profile_name_revision"("id", "account_id");
ALTER TABLE "community_post" ADD CONSTRAINT "community_post_accepted_revision_target_fkey" FOREIGN KEY ("accepted_revision_id", "id") REFERENCES "community_content_revision"("id", "post_id") ON DELETE RESTRICT;
ALTER TABLE "community_comment" ADD CONSTRAINT "community_comment_accepted_revision_target_fkey" FOREIGN KEY ("accepted_revision_id", "id") REFERENCES "community_content_revision"("id", "comment_id") ON DELETE RESTRICT;
ALTER TABLE "profile" ADD CONSTRAINT "profile_accepted_name_revision_account_fkey" FOREIGN KEY ("accepted_name_revision_id", "account_id") REFERENCES "profile_name_revision"("id", "account_id") ON DELETE RESTRICT;

ALTER TABLE "moderation_case" ADD CONSTRAINT "moderation_case_kind_check" CHECK ("case_kind" IN ('REVIEW', 'REPORT'));
ALTER TABLE "moderation_case" ADD CONSTRAINT "moderation_case_target_kind_check" CHECK ("target_kind" IN ('POST', 'COMMENT', 'PROFILE_NAME'));
ALTER TABLE "moderation_case" ADD CONSTRAINT "moderation_case_status_check" CHECK ("status" IN ('REPORTED', 'UNDER_REVIEW', 'CLOSED'));
ALTER TABLE "moderation_case" ADD CONSTRAINT "moderation_case_version_check" CHECK ("version" > 0 AND ("target_version" IS NULL OR "target_version" > 0));
ALTER TABLE "moderation_case" ADD CONSTRAINT "moderation_case_shape_check" CHECK (("case_kind" = 'REPORT' AND "reporter_account_id" IS NOT NULL AND "submission_key" IS NOT NULL AND "target_kind" IN ('POST', 'COMMENT') AND "target_revision_id" IS NOT NULL AND "target_version" IS NOT NULL) OR ("case_kind" = 'REVIEW' AND "reporter_account_id" IS NULL AND "submission_key" IS NULL AND "target_revision_id" IS NOT NULL AND "target_version" IS NOT NULL));
ALTER TABLE "moderation_case" ADD CONSTRAINT "moderation_case_reason_check" CHECK (length(trim("reason_code")) > 0);
CREATE UNIQUE INDEX "moderation_case_one_review_per_revision" ON "moderation_case"("target_kind", "target_revision_id") WHERE "case_kind" = 'REVIEW';
ALTER TABLE "moderation_decision" ADD CONSTRAINT "moderation_decision_action_check" CHECK ("action_kind" IN ('ACCEPT_REVISION', 'REJECT_REVISION', 'HIDE_CONTENT'));
ALTER TABLE "moderation_decision" ADD CONSTRAINT "moderation_decision_reason_check" CHECK (length(trim("reason_code")) > 0 AND length(trim("reviewer_ref")) > 0 AND length(trim("authority_ref")) > 0);
ALTER TABLE "moderation_decision" ADD CONSTRAINT "moderation_decision_revision_shape_check" CHECK (("action_kind" = 'HIDE_CONTENT' AND "content_revision_id" IS NULL AND "profile_name_revision_id" IS NULL) OR ("action_kind" <> 'HIDE_CONTENT' AND (("content_revision_id" IS NOT NULL) <> ("profile_name_revision_id" IS NOT NULL))));
CREATE UNIQUE INDEX "moderation_decision_one_per_case" ON "moderation_decision"("case_id");
