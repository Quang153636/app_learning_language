CREATE TABLE "camera_request" (
  "id" UUID NOT NULL,
  "account_id" UUID NOT NULL,
  "environment_id" UUID NOT NULL,
  "origin_session_id" UUID NOT NULL,
  "context_version" BIGINT NOT NULL,
  "image_key" TEXT,
  "image_digest" TEXT NOT NULL,
  "width" INTEGER NOT NULL,
  "height" INTEGER NOT NULL,
  "status" TEXT NOT NULL,
  "version" INTEGER NOT NULL DEFAULT 1,
  "generation" INTEGER NOT NULL DEFAULT 1,
  "candidates" JSONB,
  "selected_candidate_id" TEXT,
  "failure_code" TEXT,
  "received_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "use_expires_at" TIMESTAMPTZ(6) NOT NULL,
  "cleanup_due_at" TIMESTAMPTZ(6) NOT NULL,
  "cleaned_at" TIMESTAMPTZ(6),
  "processing_started_at" TIMESTAMPTZ(6),
  CONSTRAINT "camera_request_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "camera_request_status_check" CHECK (status IN ('PENDING','PROCESSING','DETECTED','NO_RESULT','FAILED','SELECTED','CANCELED','INVALIDATED','EXPIRED')),
  CONSTRAINT "camera_request_dimensions_check" CHECK (width > 0 AND height > 0),
  CONSTRAINT "camera_request_generation_check" CHECK (generation > 0 AND version > 0),
  CONSTRAINT "camera_request_account_id_fkey" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT "camera_request_environment_fkey" FOREIGN KEY ("account_id", "environment_id") REFERENCES "learning_environment"("account_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT "camera_request_session_fkey" FOREIGN KEY ("account_id", "origin_session_id") REFERENCES "auth_session"("account_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE
);
CREATE INDEX "camera_request_status_received_at_idx" ON "camera_request"("status", "received_at");
CREATE INDEX "camera_request_cleanup_due_at_cleaned_at_idx" ON "camera_request"("cleanup_due_at", "cleaned_at");
CREATE INDEX "camera_request_account_id_environment_id_idx" ON "camera_request"("account_id", "environment_id");
