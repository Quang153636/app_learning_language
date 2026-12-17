ALTER TABLE "study_question" ADD COLUMN "quiz_direction" TEXT;
ALTER TABLE "study_question" ADD CONSTRAINT "study_question_quiz_direction_check"
  CHECK ("quiz_direction" IS NULL OR "quiz_direction" IN ('TERM_TO_MEANING', 'MEANING_TO_TERM'));

ALTER TABLE "study_assessment" ADD COLUMN "selected_option_id" UUID;

CREATE TABLE "study_option" (
  "id" UUID NOT NULL,
  "environment_id" UUID NOT NULL,
  "question_id" UUID NOT NULL,
  "source_item_id" UUID NOT NULL,
  "source_material_version" INTEGER NOT NULL,
  "position" INTEGER NOT NULL,
  "text" TEXT NOT NULL,
  "is_correct" BOOLEAN NOT NULL,
  CONSTRAINT "study_option_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "study_option_position_check" CHECK ("position" >= 0 AND "position" < 4),
  CONSTRAINT "study_option_material_version_check" CHECK ("source_material_version" > 0)
);
CREATE UNIQUE INDEX "study_option_question_id_position_key" ON "study_option"("question_id", "position");
CREATE UNIQUE INDEX "study_option_one_correct_per_question" ON "study_option"("question_id") WHERE "is_correct";
CREATE INDEX "study_option_environment_id_source_item_id_idx" ON "study_option"("environment_id", "source_item_id");
ALTER TABLE "study_option" ADD CONSTRAINT "study_option_environment_id_question_id_fkey"
  FOREIGN KEY ("environment_id", "question_id") REFERENCES "study_question"("environment_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE "study_option" ADD CONSTRAINT "study_option_environment_id_source_item_id_fkey"
  FOREIGN KEY ("environment_id", "source_item_id") REFERENCES "vocabulary_item"("environment_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;
