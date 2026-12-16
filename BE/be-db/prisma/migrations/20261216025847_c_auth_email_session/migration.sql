-- AlterTable
ALTER TABLE "account" ADD COLUMN     "display_name" TEXT;

-- CreateTable
CREATE TABLE "email_claim" (
    "email_key" TEXT NOT NULL,
    "claim_kind" TEXT NOT NULL,
    "registration_id" UUID,
    "account_id" UUID,
    "claimed_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "email_claim_pkey" PRIMARY KEY ("email_key")
);

-- CreateTable
CREATE TABLE "registration_attempt" (
    "id" UUID NOT NULL,
    "email" TEXT NOT NULL,
    "email_key" TEXT NOT NULL,
    "display_name" TEXT NOT NULL,
    "password_hash" TEXT NOT NULL,
    "flow_secret_digest" TEXT NOT NULL,
    "terms_version" TEXT NOT NULL,
    "privacy_version" TEXT NOT NULL,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "expires_at" TIMESTAMPTZ(6) NOT NULL,
    "email_verified_at" TIMESTAMPTZ(6),
    "status" TEXT NOT NULL,

    CONSTRAINT "registration_attempt_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "password_credential" (
    "account_id" UUID NOT NULL,
    "password_hash" TEXT NOT NULL,
    "updated_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "password_credential_pkey" PRIMARY KEY ("account_id")
);

-- CreateTable
CREATE TABLE "otp_challenge" (
    "id" UUID NOT NULL,
    "email_key" TEXT NOT NULL,
    "purpose" TEXT NOT NULL,
    "flow_id" UUID NOT NULL,
    "code_digest" TEXT NOT NULL,
    "issued_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "expires_at" TIMESTAMPTZ(6) NOT NULL,
    "failed_attempts" INTEGER NOT NULL DEFAULT 0,
    "used_at" TIMESTAMPTZ(6),
    "invalidated_at" TIMESTAMPTZ(6),

    CONSTRAINT "otp_challenge_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "otp_rate_state" (
    "email_key" TEXT NOT NULL,
    "purpose" TEXT NOT NULL,
    "failed_total" INTEGER NOT NULL DEFAULT 0,
    "restricted_until" TIMESTAMPTZ(6),

    CONSTRAINT "otp_rate_state_pkey" PRIMARY KEY ("email_key","purpose")
);

-- CreateTable
CREATE TABLE "verification_proof" (
    "id" UUID NOT NULL,
    "email_key" TEXT NOT NULL,
    "purpose" TEXT NOT NULL,
    "flow_id" UUID NOT NULL,
    "proof_digest" TEXT NOT NULL,
    "issued_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "expires_at" TIMESTAMPTZ(6) NOT NULL,
    "consumed_at" TIMESTAMPTZ(6),

    CONSTRAINT "verification_proof_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "registration_policy_action" (
    "id" BIGSERIAL NOT NULL,
    "registration_id" UUID NOT NULL,
    "document_kind" TEXT NOT NULL,
    "document_version" TEXT NOT NULL,
    "action_kind" TEXT NOT NULL,
    "acted_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "registration_policy_action_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "auth_session" (
    "id" UUID NOT NULL,
    "account_id" UUID NOT NULL,
    "secret_digest" TEXT NOT NULL,
    "issued_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "last_user_activity_at" TIMESTAMPTZ(6) NOT NULL,
    "absolute_expires_at" TIMESTAMPTZ(6) NOT NULL,
    "idle_seconds" INTEGER NOT NULL,
    "remember_me" BOOLEAN NOT NULL,
    "revoked_at" TIMESTAMPTZ(6),

    CONSTRAINT "auth_session_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "email_claim_registration_id_key" ON "email_claim"("registration_id");

-- CreateIndex
CREATE UNIQUE INDEX "email_claim_account_id_key" ON "email_claim"("account_id");

-- CreateIndex
CREATE UNIQUE INDEX "registration_attempt_flow_secret_digest_key" ON "registration_attempt"("flow_secret_digest");

-- CreateIndex
CREATE INDEX "registration_attempt_email_key_status_idx" ON "registration_attempt"("email_key", "status");

-- CreateIndex
CREATE INDEX "otp_challenge_email_key_purpose_issued_at_idx" ON "otp_challenge"("email_key", "purpose", "issued_at");

-- CreateIndex
CREATE INDEX "otp_challenge_flow_id_purpose_issued_at_idx" ON "otp_challenge"("flow_id", "purpose", "issued_at");

-- CreateIndex
CREATE UNIQUE INDEX "verification_proof_proof_digest_key" ON "verification_proof"("proof_digest");

-- CreateIndex
CREATE INDEX "verification_proof_flow_id_purpose_idx" ON "verification_proof"("flow_id", "purpose");

-- CreateIndex
CREATE UNIQUE INDEX "auth_session_secret_digest_key" ON "auth_session"("secret_digest");

-- CreateIndex
CREATE INDEX "auth_session_account_id_revoked_at_idx" ON "auth_session"("account_id", "revoked_at");

-- AddForeignKey
ALTER TABLE "email_claim" ADD CONSTRAINT "email_claim_registration_id_fkey" FOREIGN KEY ("registration_id") REFERENCES "registration_attempt"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "email_claim" ADD CONSTRAINT "email_claim_account_id_fkey" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "password_credential" ADD CONSTRAINT "password_credential_account_id_fkey" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "otp_challenge" ADD CONSTRAINT "otp_challenge_flow_id_fkey" FOREIGN KEY ("flow_id") REFERENCES "registration_attempt"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "verification_proof" ADD CONSTRAINT "verification_proof_flow_id_fkey" FOREIGN KEY ("flow_id") REFERENCES "registration_attempt"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "registration_policy_action" ADD CONSTRAINT "registration_policy_action_registration_id_fkey" FOREIGN KEY ("registration_id") REFERENCES "registration_attempt"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "auth_session" ADD CONSTRAINT "auth_session_account_id_fkey" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- Reviewed Identity invariants beyond Prisma's portable schema notation.
ALTER TABLE "email_claim" ADD CONSTRAINT "email_claim_owner_check" CHECK
  ((claim_kind = 'PENDING' AND registration_id IS NOT NULL AND account_id IS NULL)
   OR (claim_kind = 'ACCOUNT' AND registration_id IS NULL AND account_id IS NOT NULL));
ALTER TABLE "registration_attempt" ADD CONSTRAINT "registration_attempt_status_check"
  CHECK (status IN ('PENDING', 'COMPLETED', 'EXPIRED', 'REPLACED'));
ALTER TABLE "registration_attempt" ADD CONSTRAINT "registration_attempt_expiry_check"
  CHECK (expires_at = created_at + INTERVAL '168 hours');
ALTER TABLE "otp_challenge" ADD CONSTRAINT "otp_challenge_purpose_check"
  CHECK (purpose = 'INITIAL_REGISTRATION');
ALTER TABLE "otp_challenge" ADD CONSTRAINT "otp_challenge_attempts_check"
  CHECK (failed_attempts BETWEEN 0 AND 5);
ALTER TABLE "otp_challenge" ADD CONSTRAINT "otp_challenge_expiry_check"
  CHECK (expires_at = issued_at + INTERVAL '600 seconds');
ALTER TABLE "otp_rate_state" ADD CONSTRAINT "otp_rate_purpose_check"
  CHECK (purpose = 'INITIAL_REGISTRATION');
ALTER TABLE "otp_rate_state" ADD CONSTRAINT "otp_rate_failed_check"
  CHECK (failed_total BETWEEN 0 AND 10);
ALTER TABLE "verification_proof" ADD CONSTRAINT "verification_proof_purpose_check"
  CHECK (purpose = 'INITIAL_REGISTRATION');
ALTER TABLE "verification_proof" ADD CONSTRAINT "verification_proof_expiry_check"
  CHECK (expires_at = issued_at + INTERVAL '900 seconds');
ALTER TABLE "auth_session" ADD CONSTRAINT "auth_session_lifetime_check"
  CHECK ((remember_me AND absolute_expires_at = issued_at + INTERVAL '30 days' AND idle_seconds = 604800)
      OR (NOT remember_me AND absolute_expires_at = issued_at + INTERVAL '7 days' AND idle_seconds = 86400));
