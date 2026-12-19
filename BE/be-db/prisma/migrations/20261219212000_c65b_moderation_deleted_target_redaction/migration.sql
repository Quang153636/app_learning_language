-- A deleted UGC target cannot keep a content-revision FK just to satisfy audit integrity.
-- The redaction clocks are explicit; an undecided case is closed against late review.
ALTER TABLE moderation_decision ADD COLUMN content_redacted_at timestamptz(6) NULL;

ALTER TABLE moderation_case DROP CONSTRAINT moderation_case_status_check;
ALTER TABLE moderation_case ADD CONSTRAINT moderation_case_status_check
  CHECK (status IN ('REPORTED', 'UNDER_REVIEW', 'CLOSED', 'TARGET_DELETED'));

ALTER TABLE moderation_case DROP CONSTRAINT moderation_case_shape_check;
ALTER TABLE moderation_case ADD CONSTRAINT moderation_case_shape_check CHECK (
  ((case_kind = 'REPORT' AND reporter_account_id IS NOT NULL AND submission_key IS NOT NULL AND target_kind IN ('POST', 'COMMENT'))
   OR (case_kind = 'REVIEW' AND reporter_account_id IS NULL AND submission_key IS NULL))
  AND target_version IS NOT NULL
  AND ((target_deleted_at IS NULL AND target_revision_id IS NOT NULL)
       OR (target_deleted_at IS NOT NULL AND target_revision_id IS NULL AND status IN ('CLOSED', 'TARGET_DELETED')))
);

ALTER TABLE moderation_decision DROP CONSTRAINT moderation_decision_revision_shape_check;
ALTER TABLE moderation_decision ADD CONSTRAINT moderation_decision_revision_shape_check CHECK (
  (action_kind = 'HIDE_CONTENT' AND content_revision_id IS NULL AND profile_name_revision_id IS NULL)
  OR (action_kind <> 'HIDE_CONTENT' AND
      ((content_revision_id IS NOT NULL AND profile_name_revision_id IS NULL AND content_redacted_at IS NULL)
       OR (content_revision_id IS NULL AND profile_name_revision_id IS NOT NULL AND content_redacted_at IS NULL)
       OR (content_revision_id IS NULL AND profile_name_revision_id IS NULL AND content_redacted_at IS NOT NULL)))
);
