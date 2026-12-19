CREATE INDEX moderation_case_target_deleted_at_idx
  ON moderation_case(target_deleted_at) WHERE target_deleted_at IS NOT NULL;
CREATE INDEX moderation_decision_decided_at_case_idx
  ON moderation_decision(decided_at, case_id);
