-- CreateTable
CREATE TABLE "study_session" (
    "id" UUID NOT NULL,
    "account_id" UUID NOT NULL,
    "environment_id" UUID NOT NULL,
    "origin_session_id" UUID NOT NULL,
    "context_version" BIGINT NOT NULL,
    "mode" TEXT NOT NULL,
    "source_kind" TEXT NOT NULL,
    "source_collection_id" UUID,
    "status" TEXT NOT NULL,
    "started_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "ended_at" TIMESTAMPTZ(6),
    "version" INTEGER NOT NULL DEFAULT 1,

    CONSTRAINT "study_session_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "study_question" (
    "id" UUID NOT NULL,
    "environment_id" UUID NOT NULL,
    "session_id" UUID NOT NULL,
    "vocabulary_item_id" UUID NOT NULL,
    "item_material_version" INTEGER NOT NULL,
    "sequence" INTEGER NOT NULL,
    "front" TEXT NOT NULL,
    "back" TEXT NOT NULL,
    "reading_text" TEXT,
    "example_target" TEXT,
    "example_vi" TEXT,
    "revealed_at" TIMESTAMPTZ(6),
    "status" TEXT NOT NULL DEFAULT 'FROZEN',
    "version" INTEGER NOT NULL DEFAULT 1,

    CONSTRAINT "study_question_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "study_session_account_id_environment_id_status_idx" ON "study_session"("account_id", "environment_id", "status");

-- CreateIndex
CREATE UNIQUE INDEX "study_session_environment_id_id_key" ON "study_session"("environment_id", "id");

-- CreateIndex
CREATE UNIQUE INDEX "study_question_session_id_vocabulary_item_id_key" ON "study_question"("session_id", "vocabulary_item_id");

-- CreateIndex
CREATE UNIQUE INDEX "study_question_session_id_sequence_key" ON "study_question"("session_id", "sequence");

-- AddForeignKey
ALTER TABLE "study_session" ADD CONSTRAINT "study_session_account_id_fkey" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "study_session" ADD CONSTRAINT "study_session_account_id_environment_id_fkey" FOREIGN KEY ("account_id", "environment_id") REFERENCES "learning_environment"("account_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "study_session" ADD CONSTRAINT "study_session_account_id_origin_session_id_fkey" FOREIGN KEY ("account_id", "origin_session_id") REFERENCES "auth_session"("account_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "study_question" ADD CONSTRAINT "study_question_environment_id_session_id_fkey" FOREIGN KEY ("environment_id", "session_id") REFERENCES "study_session"("environment_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "study_question" ADD CONSTRAINT "study_question_environment_id_vocabulary_item_id_fkey" FOREIGN KEY ("environment_id", "vocabulary_item_id") REFERENCES "vocabulary_item"("environment_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- The source is an exact live Collection at acceptance time; this FK retains its identity.
ALTER TABLE "study_session" ADD CONSTRAINT "study_session_environment_id_source_collection_id_fkey" FOREIGN KEY ("environment_id", "source_collection_id") REFERENCES "collection"("environment_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE "study_session" ADD CONSTRAINT "study_session_mode_check" CHECK ("mode" IN ('FLASHCARD', 'QUIZ'));
ALTER TABLE "study_session" ADD CONSTRAINT "study_session_source_check" CHECK (("source_kind" = 'ALL' AND "source_collection_id" IS NULL) OR ("source_kind" = 'COLLECTION' AND "source_collection_id" IS NOT NULL));
ALTER TABLE "study_session" ADD CONSTRAINT "study_session_status_check" CHECK ("status" IN ('ACTIVE', 'PAUSED', 'COMPLETED', 'ABANDONED', 'INVALID'));
ALTER TABLE "study_session" ADD CONSTRAINT "study_session_version_check" CHECK ("version" > 0 AND "context_version" > 0);
ALTER TABLE "study_question" ADD CONSTRAINT "study_question_status_check" CHECK ("status" IN ('FROZEN', 'REVEALED', 'ANSWERED', 'INVALID'));
ALTER TABLE "study_question" ADD CONSTRAINT "study_question_version_check" CHECK ("version" > 0 AND "sequence" > 0 AND "item_material_version" > 0);
