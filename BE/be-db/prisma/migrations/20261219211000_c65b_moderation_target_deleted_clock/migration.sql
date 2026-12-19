-- The deleted-target audit outer cap starts at this event even if review never finishes.
ALTER TABLE moderation_case ADD COLUMN target_deleted_at timestamptz(6) NULL;
