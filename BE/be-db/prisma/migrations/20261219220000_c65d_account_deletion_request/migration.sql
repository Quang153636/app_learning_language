-- I21 internal lifecycle. The optional FK detaches on Account physical deletion;
-- the receipt retains only process identity, status and clocks for bounded status/replay.
CREATE TABLE account_deletion_request (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  account_id uuid UNIQUE REFERENCES account(id) ON DELETE SET NULL ON UPDATE NO ACTION,
  accepted_at timestamptz(6) NOT NULL,
  active_data_due_at timestamptz(6) NOT NULL,
  status text NOT NULL,
  completed_at timestamptz(6) NULL,
  expires_at timestamptz(6) NOT NULL,
  version integer NOT NULL DEFAULT 1,
  CONSTRAINT account_deletion_request_status_check CHECK (status IN
    ('PENDING_ACTIVE_CLEANUP','PENDING_MEDIA_CLEANUP','COMPLETE_ACTIVE','FAILED_ACTIVE_CLEANUP')),
  CONSTRAINT account_deletion_request_clock_check CHECK (
    active_data_due_at = accepted_at + INTERVAL '7 days' AND expires_at > accepted_at
    AND ((status = 'COMPLETE_ACTIVE' AND completed_at IS NOT NULL)
      OR (status <> 'COMPLETE_ACTIVE' AND completed_at IS NULL)))
);
CREATE INDEX account_deletion_request_status_due_idx ON account_deletion_request(status, active_data_due_at);
CREATE INDEX account_deletion_request_expiry_idx ON account_deletion_request(expires_at);
