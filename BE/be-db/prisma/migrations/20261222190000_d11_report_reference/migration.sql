-- CreateTable
CREATE TABLE "moderation_report_reference" (
    "digest" TEXT NOT NULL,
    "reporter_account_id" UUID NOT NULL,
    "subject_account_id" UUID NOT NULL,
    "environment_id" UUID NOT NULL,
    "target_kind" TEXT NOT NULL,
    "target_id" UUID NOT NULL,
    "revision_id" UUID NOT NULL,
    "target_version" INTEGER NOT NULL,
    "created_at" TIMESTAMPTZ(6) NOT NULL,
    "expires_at" TIMESTAMPTZ(6) NOT NULL,

    CONSTRAINT "moderation_report_reference_pkey" PRIMARY KEY ("digest")
);

-- CreateIndex
CREATE INDEX "moderation_report_reference_expires_at_idx" ON "moderation_report_reference"("expires_at");

-- AddForeignKey
ALTER TABLE "moderation_report_reference" ADD CONSTRAINT "moderation_report_reference_reporter_account_id_fkey" FOREIGN KEY ("reporter_account_id") REFERENCES "account"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "moderation_report_reference" ADD CONSTRAINT "moderation_report_reference_subject_account_id_fkey" FOREIGN KEY ("subject_account_id") REFERENCES "account"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "moderation_report_reference" ADD CONSTRAINT "moderation_report_reference_revision_id_fkey" FOREIGN KEY ("revision_id") REFERENCES "community_content_revision"("id") ON DELETE CASCADE ON UPDATE CASCADE;

ALTER TABLE moderation_report_reference ADD CONSTRAINT reference_lifetime_check CHECK (expires_at = created_at + interval '24 hours');
ALTER TABLE moderation_report_reference ADD CONSTRAINT reference_kind_check CHECK (target_kind IN ('POST','COMMENT') AND target_version > 0);
ALTER TABLE moderation_case DROP CONSTRAINT moderation_case_target_kind_check;
ALTER TABLE moderation_case ADD CONSTRAINT moderation_case_target_kind_check CHECK (target_kind IN ('POST','COMMENT','PROFILE_NAME','ACCOUNT'));
ALTER TABLE moderation_case DROP CONSTRAINT moderation_case_shape_check;
ALTER TABLE moderation_case ADD CONSTRAINT moderation_case_shape_check CHECK (
 ((case_kind = 'REPORT' AND reporter_account_id IS NOT NULL AND submission_key IS NOT NULL AND target_kind IN ('POST','COMMENT','ACCOUNT'))
 OR (case_kind = 'REVIEW' AND reporter_account_id IS NULL AND submission_key IS NULL))
 AND target_version IS NOT NULL AND ((target_deleted_at IS NULL AND target_revision_id IS NOT NULL)
 OR (target_deleted_at IS NOT NULL AND target_revision_id IS NULL AND status IN ('CLOSED','TARGET_DELETED'))));
