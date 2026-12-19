-- C6.5B: minimal E05 outcome after the Environment source is physically removed.
CREATE TABLE environment_deletion_receipt (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  account_id uuid NOT NULL REFERENCES account(id) ON DELETE RESTRICT,
  environment_id uuid NOT NULL UNIQUE,
  active_environment_id uuid NULL,
  context_version_after bigint NOT NULL,
  status text NOT NULL,
  accepted_at timestamptz(6) NOT NULL,
  cleanup_due_at timestamptz(6) NOT NULL,
  completed_at timestamptz(6) NULL,
  expires_at timestamptz(6) NOT NULL,
  CONSTRAINT environment_deletion_receipt_status_check
    CHECK (status IN ('PENDING_ACTIVE_CLEANUP', 'COMPLETE_ACTIVE')),
  CONSTRAINT environment_deletion_receipt_clock_check
    CHECK (cleanup_due_at >= accepted_at AND expires_at > accepted_at)
);
CREATE INDEX environment_deletion_receipt_account_expiry_idx
  ON environment_deletion_receipt(account_id, expires_at);

