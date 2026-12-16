-- Correct PostgreSQL three-valued CHECK behavior: a private audio reference
-- requires a non-null content version that exactly matches the current text.
ALTER TABLE "vocabulary_item" DROP CONSTRAINT "vocabulary_item_audio_version_check";
ALTER TABLE "vocabulary_item" ADD CONSTRAINT "vocabulary_item_audio_version_check"
  CHECK ("audio_object_key" IS NULL OR
    ("audio_content_version" IS NOT NULL AND "audio_content_version" = "content_version"));
