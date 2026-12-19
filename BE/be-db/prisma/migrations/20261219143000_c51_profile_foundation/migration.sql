CREATE TABLE "profile" (
    "account_id" UUID NOT NULL,
    "display_name" TEXT NOT NULL,
    "age_eligibility" TEXT NOT NULL DEFAULT 'UNKNOWN',
    "age_declared_at" TIMESTAMPTZ(6),
    "version" INTEGER NOT NULL DEFAULT 1,
    "updated_at" TIMESTAMPTZ(6) NOT NULL,
    CONSTRAINT "profile_pkey" PRIMARY KEY ("account_id"),
    CONSTRAINT "profile_age_eligibility_check" CHECK ("age_eligibility" IN ('UNKNOWN', 'UNDER_18', 'DECLARED_ADULT')),
    CONSTRAINT "profile_age_timestamp_check" CHECK (("age_eligibility" = 'UNKNOWN' AND "age_declared_at" IS NULL) OR ("age_eligibility" <> 'UNKNOWN' AND "age_declared_at" IS NOT NULL))
);
ALTER TABLE "profile" ADD CONSTRAINT "profile_account_id_fkey"
FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

CREATE TABLE "profile_name_revision" (
    "id" UUID NOT NULL,
    "account_id" UUID NOT NULL,
    "revision_no" INTEGER NOT NULL,
    "proposed_name" TEXT NOT NULL,
    "status" TEXT NOT NULL,
    "submitted_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "decided_at" TIMESTAMPTZ(6),
    CONSTRAINT "profile_name_revision_pkey" PRIMARY KEY ("id"),
    CONSTRAINT "profile_name_revision_status_check" CHECK ("status" IN ('PENDING', 'ACCEPTED', 'REJECTED', 'SUPERSEDED'))
);
CREATE UNIQUE INDEX "profile_name_revision_account_id_revision_no_key" ON "profile_name_revision"("account_id", "revision_no");
CREATE INDEX "profile_name_revision_account_id_status_idx" ON "profile_name_revision"("account_id", "status");
CREATE UNIQUE INDEX "profile_name_revision_one_pending_per_account" ON "profile_name_revision"("account_id") WHERE "status" = 'PENDING';
ALTER TABLE "profile_name_revision" ADD CONSTRAINT "profile_name_revision_account_id_fkey"
FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- Existing local accounts with valid accepted names gain a Profile row without
-- changing Account, Environment, Study or Progress facts.
INSERT INTO "profile" ("account_id", "display_name", "age_eligibility", "version", "updated_at")
SELECT "id", "display_name", 'UNKNOWN', 1, CURRENT_TIMESTAMP FROM "account"
WHERE "display_name" IS NOT NULL AND length(trim("display_name")) BETWEEN 1 AND 60;
