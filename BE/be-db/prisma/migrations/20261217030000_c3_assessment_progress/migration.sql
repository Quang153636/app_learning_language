-- CreateTable
CREATE TABLE "study_assessment" (
    "id" UUID NOT NULL,
    "question_id" UUID NOT NULL,
    "account_id" UUID NOT NULL,
    "environment_id" UUID NOT NULL,
    "learning_day_id" UUID NOT NULL,
    "original_sequence" BIGINT NOT NULL,
    "original_accepted_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "effective_kind" TEXT NOT NULL,
    "rating" TEXT,
    "version" INTEGER NOT NULL DEFAULT 1,
    "updated_at" TIMESTAMPTZ(6) NOT NULL,

    CONSTRAINT "study_assessment_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "environment_day" (
    "id" UUID NOT NULL,
    "account_id" UUID NOT NULL,
    "environment_id" UUID NOT NULL,
    "learning_day_id" UUID NOT NULL,
    "goal_target" INTEGER NOT NULL,
    "distinct_practiced_count" INTEGER NOT NULL DEFAULT 0,
    "xp_total" INTEGER NOT NULL DEFAULT 0,
    "goal_completed_at" TIMESTAMPTZ(6),
    "version" INTEGER NOT NULL DEFAULT 1,

    CONSTRAINT "environment_day_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "daily_item_credit" (
    "environment_day_id" UUID NOT NULL,
    "environment_id" UUID NOT NULL,
    "vocabulary_item_id" UUID NOT NULL,
    "source_assessment_id" UUID NOT NULL,
    "xp_awarded" INTEGER NOT NULL,
    "credited_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "daily_item_credit_pkey" PRIMARY KEY ("environment_day_id","vocabulary_item_id")
);

-- CreateTable
CREATE TABLE "vocabulary_progress" (
    "vocabulary_item_id" UUID NOT NULL,
    "environment_id" UUID NOT NULL,
    "material_version" INTEGER NOT NULL,
    "status" TEXT NOT NULL,
    "next_due_ordinal" BIGINT,
    "last_result_id" UUID,
    "updated_at" TIMESTAMPTZ(6) NOT NULL,
    "version" INTEGER NOT NULL DEFAULT 1,

    CONSTRAINT "vocabulary_progress_pkey" PRIMARY KEY ("vocabulary_item_id")
);

-- CreateIndex
CREATE UNIQUE INDEX "study_assessment_question_id_key" ON "study_assessment"("question_id");
CREATE UNIQUE INDEX "study_assessment_environment_id_question_id_key" ON "study_assessment"("environment_id", "question_id");
CREATE UNIQUE INDEX "study_question_environment_id_id_key" ON "study_question"("environment_id", "id");

-- CreateIndex
CREATE INDEX "study_assessment_account_id_original_sequence_idx" ON "study_assessment"("account_id", "original_sequence");

-- CreateIndex
CREATE UNIQUE INDEX "study_assessment_environment_id_id_key" ON "study_assessment"("environment_id", "id");

-- CreateIndex
CREATE UNIQUE INDEX "environment_day_environment_id_learning_day_id_key" ON "environment_day"("environment_id", "learning_day_id");

-- CreateIndex
CREATE UNIQUE INDEX "environment_day_environment_id_id_key" ON "environment_day"("environment_id", "id");

-- CreateIndex
CREATE UNIQUE INDEX "daily_item_credit_source_assessment_id_key" ON "daily_item_credit"("source_assessment_id");

-- CreateIndex
CREATE UNIQUE INDEX "vocabulary_progress_environment_id_vocabulary_item_id_key" ON "vocabulary_progress"("environment_id", "vocabulary_item_id");

-- CreateIndex
CREATE UNIQUE INDEX "learning_day_account_id_id_key" ON "learning_day"("account_id", "id");

-- AddForeignKey
ALTER TABLE "study_assessment" ADD CONSTRAINT "study_assessment_environment_id_question_id_fkey" FOREIGN KEY ("environment_id", "question_id") REFERENCES "study_question"("environment_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "study_assessment" ADD CONSTRAINT "study_assessment_account_id_fkey" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "study_assessment" ADD CONSTRAINT "study_assessment_account_id_environment_id_fkey" FOREIGN KEY ("account_id", "environment_id") REFERENCES "learning_environment"("account_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "study_assessment" ADD CONSTRAINT "study_assessment_account_id_learning_day_id_fkey" FOREIGN KEY ("account_id", "learning_day_id") REFERENCES "learning_day"("account_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "environment_day" ADD CONSTRAINT "environment_day_account_id_fkey" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "environment_day" ADD CONSTRAINT "environment_day_account_id_environment_id_fkey" FOREIGN KEY ("account_id", "environment_id") REFERENCES "learning_environment"("account_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "environment_day" ADD CONSTRAINT "environment_day_account_id_learning_day_id_fkey" FOREIGN KEY ("account_id", "learning_day_id") REFERENCES "learning_day"("account_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "daily_item_credit" ADD CONSTRAINT "daily_item_credit_environment_id_environment_day_id_fkey" FOREIGN KEY ("environment_id", "environment_day_id") REFERENCES "environment_day"("environment_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "daily_item_credit" ADD CONSTRAINT "daily_item_credit_environment_id_fkey" FOREIGN KEY ("environment_id") REFERENCES "learning_environment"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "daily_item_credit" ADD CONSTRAINT "daily_item_credit_environment_id_vocabulary_item_id_fkey" FOREIGN KEY ("environment_id", "vocabulary_item_id") REFERENCES "vocabulary_item"("environment_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "daily_item_credit" ADD CONSTRAINT "daily_item_credit_environment_id_source_assessment_id_fkey" FOREIGN KEY ("environment_id", "source_assessment_id") REFERENCES "study_assessment"("environment_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "vocabulary_progress" ADD CONSTRAINT "vocabulary_progress_environment_id_vocabulary_item_id_fkey" FOREIGN KEY ("environment_id", "vocabulary_item_id") REFERENCES "vocabulary_item"("environment_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "vocabulary_progress" ADD CONSTRAINT "vocabulary_progress_environment_id_fkey" FOREIGN KEY ("environment_id") REFERENCES "learning_environment"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "vocabulary_progress" ADD CONSTRAINT "vocabulary_progress_environment_id_last_result_id_fkey" FOREIGN KEY ("environment_id", "last_result_id") REFERENCES "study_assessment"("environment_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE "study_assessment" ADD CONSTRAINT "study_assessment_kind_check" CHECK ("effective_kind" IN ('POSITIVE', 'NEGATIVE') AND "rating" IN ('REMEMBERED', 'NOT_REMEMBERED'));
ALTER TABLE "study_assessment" ADD CONSTRAINT "study_assessment_version_check" CHECK ("version" > 0 AND "original_sequence" > 0);
ALTER TABLE "environment_day" ADD CONSTRAINT "environment_day_totals_check" CHECK ("goal_target" IN (5,10,20) AND "distinct_practiced_count" >= 0 AND "xp_total" BETWEEN 0 AND 100 AND "xp_total" <= "distinct_practiced_count" * 5 AND "version" > 0);
ALTER TABLE "daily_item_credit" ADD CONSTRAINT "daily_item_credit_xp_check" CHECK ("xp_awarded" IN (0,5));
ALTER TABLE "vocabulary_progress" ADD CONSTRAINT "vocabulary_progress_state_check" CHECK ("status" IN ('NOT_STUDIED','LEARNING','NEEDS_REVIEW','MASTERED') AND "material_version" > 0 AND "version" > 0);
