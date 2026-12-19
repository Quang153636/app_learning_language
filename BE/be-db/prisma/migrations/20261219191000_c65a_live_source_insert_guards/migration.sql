-- Detached historical references remain readable after physical source deletion.
-- New references require a live same-Environment source, locked against concurrent deletion.
CREATE FUNCTION c65a_require_live_vocabulary_source() RETURNS trigger AS $$
DECLARE source_id uuid;
BEGIN
  source_id := (to_jsonb(NEW)->>TG_ARGV[0])::uuid;
  PERFORM 1 FROM vocabulary_item
    WHERE id = source_id AND environment_id = NEW.environment_id AND deleted_at IS NULL
    FOR KEY SHARE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'vocabulary source unavailable' USING ERRCODE = '23503';
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE FUNCTION c65a_require_live_collection_source() RETURNS trigger AS $$
BEGIN
  IF NEW.source_collection_id IS NULL THEN RETURN NEW; END IF;
  PERFORM 1 FROM collection
    WHERE id = NEW.source_collection_id AND environment_id = NEW.environment_id AND deleted_at IS NULL
    FOR KEY SHARE;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'collection source unavailable' USING ERRCODE = '23503';
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER c65a_study_question_live_source
  BEFORE INSERT OR UPDATE OF vocabulary_item_id, environment_id ON study_question
  FOR EACH ROW EXECUTE FUNCTION c65a_require_live_vocabulary_source('vocabulary_item_id');
CREATE TRIGGER c65a_study_option_live_source
  BEFORE INSERT OR UPDATE OF source_item_id, environment_id ON study_option
  FOR EACH ROW EXECUTE FUNCTION c65a_require_live_vocabulary_source('source_item_id');
CREATE TRIGGER c65a_daily_credit_live_source
  BEFORE INSERT OR UPDATE OF vocabulary_item_id, environment_id ON daily_item_credit
  FOR EACH ROW EXECUTE FUNCTION c65a_require_live_vocabulary_source('vocabulary_item_id');
CREATE TRIGGER c65a_study_session_live_collection
  BEFORE INSERT OR UPDATE OF source_collection_id, environment_id ON study_session
  FOR EACH ROW EXECUTE FUNCTION c65a_require_live_collection_source();
