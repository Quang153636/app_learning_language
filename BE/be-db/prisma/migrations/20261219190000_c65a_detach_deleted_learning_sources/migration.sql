-- C6.5A: preserve accepted Study/Progress identity without retaining deleted Vocabulary or Collection rows.
-- Source UUIDs remain scoped to the surviving Environment for historical deduplication; they no longer constrain deletion of the source row.
ALTER TABLE "study_question" DROP CONSTRAINT "study_question_environment_id_vocabulary_item_id_fkey";
ALTER TABLE "study_option" DROP CONSTRAINT "study_option_environment_id_source_item_id_fkey";
ALTER TABLE "daily_item_credit" DROP CONSTRAINT "daily_item_credit_environment_id_vocabulary_item_id_fkey";
ALTER TABLE "study_session" DROP CONSTRAINT "study_session_environment_id_source_collection_id_fkey";
