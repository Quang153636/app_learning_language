-- CreateTable
CREATE TABLE "moderation_appeal" (
    "id" UUID NOT NULL,
    "decision_id" BIGINT NOT NULL,
    "applicant_id" UUID NOT NULL,
    "reason_code" TEXT NOT NULL,
    "status" TEXT NOT NULL DEFAULT 'OPEN',
    "created_at" TIMESTAMPTZ(6) NOT NULL,
    "reviewed_at" TIMESTAMPTZ(6),
    "reviewer_ref" TEXT,
    "authority_ref" TEXT,

    CONSTRAINT "moderation_appeal_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "moderation_appeal_decision_id_idx" ON "moderation_appeal"("decision_id");

-- AddForeignKey
ALTER TABLE "moderation_appeal" ADD CONSTRAINT "moderation_appeal_decision_id_fkey" FOREIGN KEY ("decision_id") REFERENCES "moderation_decision"("id") ON DELETE CASCADE ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "moderation_appeal" ADD CONSTRAINT "moderation_appeal_applicant_id_fkey" FOREIGN KEY ("applicant_id") REFERENCES "account"("id") ON DELETE CASCADE ON UPDATE CASCADE;

CREATE UNIQUE INDEX moderation_appeal_one_open ON moderation_appeal(decision_id) WHERE status = 'OPEN';
ALTER TABLE moderation_appeal ADD CONSTRAINT appeal_shape_check CHECK (
 (status = 'OPEN' AND reviewed_at IS NULL AND reviewer_ref IS NULL AND authority_ref IS NULL)
 OR (status = 'REVIEW_REQUIRED' AND reviewed_at IS NOT NULL AND reviewer_ref IS NOT NULL AND authority_ref IS NOT NULL));
