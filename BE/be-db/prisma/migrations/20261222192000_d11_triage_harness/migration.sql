-- CreateTable
CREATE TABLE "moderation_triage" (
    "case_id" UUID NOT NULL,
    "reviewer_ref" TEXT NOT NULL,
    "authority_ref" TEXT NOT NULL,
    "triaged_at" TIMESTAMPTZ(6) NOT NULL,

    "due_at" TIMESTAMPTZ(6) NOT NULL,
    CONSTRAINT "moderation_triage_pkey" PRIMARY KEY ("case_id", "due_at")
);

-- AddForeignKey
ALTER TABLE "moderation_triage" ADD CONSTRAINT "moderation_triage_case_id_fkey" FOREIGN KEY ("case_id") REFERENCES "moderation_case"("id") ON DELETE CASCADE ON UPDATE CASCADE;

DROP INDEX moderation_appeal_one_open;
CREATE UNIQUE INDEX moderation_appeal_one_open ON moderation_appeal(decision_id)
WHERE status IN ('OPEN', 'REVIEW_REQUIRED');
ALTER TABLE moderation_case ADD CONSTRAINT moderation_account_target_check CHECK (
  target_kind <> 'ACCOUNT' OR (case_kind = 'REPORT' AND target_id = subject_account_id
    AND reporter_account_id <> subject_account_id)
);
