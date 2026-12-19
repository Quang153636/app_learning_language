CREATE TABLE "vocabulary_draft" (
    "id" UUID NOT NULL,
    "account_id" UUID NOT NULL,
    "environment_id" UUID NOT NULL,
    "origin_session_id" UUID NOT NULL,
    "context_version" BIGINT NOT NULL,
    "language_code" TEXT NOT NULL,
    "source_request_ref" UUID NOT NULL,
    "source_candidate_ref" UUID NOT NULL,
    "source_label" TEXT NOT NULL,
    "box_x1" DOUBLE PRECISION NOT NULL,
    "box_y1" DOUBLE PRECISION NOT NULL,
    "box_x2" DOUBLE PRECISION NOT NULL,
    "box_y2" DOUBLE PRECISION NOT NULL,
    "status" TEXT NOT NULL,
    "version" INTEGER NOT NULL DEFAULT 1,
    "generation" INTEGER NOT NULL DEFAULT 1,
    "failure_code" TEXT,
    "term" TEXT,
    "term_key" TEXT,
    "reading_text" TEXT,
    "reading_kind" TEXT,
    "part_of_speech" TEXT,
    "meaning_vi" TEXT,
    "example_target" TEXT,
    "example_vi" TEXT,
    "content_version" INTEGER NOT NULL DEFAULT 1,
    "audio_content_version" INTEGER,
    "saved_item_id" UUID,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(6) NOT NULL,
    "expires_at" TIMESTAMPTZ(6),
    CONSTRAINT "vocabulary_draft_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX "vocabulary_draft_account_id_source_request_ref_source_candidate_ref_key"
ON "vocabulary_draft"("account_id", "source_request_ref", "source_candidate_ref");
CREATE INDEX "vocabulary_draft_account_id_environment_id_status_idx"
ON "vocabulary_draft"("account_id", "environment_id", "status");

ALTER TABLE "vocabulary_draft" ADD CONSTRAINT "vocabulary_draft_account_id_fkey"
FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE "vocabulary_draft" ADD CONSTRAINT "vocabulary_draft_account_id_environment_id_fkey"
FOREIGN KEY ("account_id", "environment_id") REFERENCES "learning_environment"("account_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE "vocabulary_item" ADD COLUMN "source_draft_id" UUID;
CREATE UNIQUE INDEX "vocabulary_item_source_draft_id_key" ON "vocabulary_item"("source_draft_id");
ALTER TABLE "vocabulary_item" ADD CONSTRAINT "vocabulary_item_source_draft_id_fkey"
FOREIGN KEY ("source_draft_id") REFERENCES "vocabulary_draft"("id") ON DELETE SET NULL ON UPDATE CASCADE;
