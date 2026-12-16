-- Session/Account composite identity lets a grant prove same-account binding in SQL.
CREATE UNIQUE INDEX "auth_session_account_id_id_key" ON "auth_session"("account_id", "id");

CREATE TABLE "reauth_grant" (
  "id" UUID NOT NULL,
  "account_id" UUID NOT NULL,
  "session_id" UUID NOT NULL,
  "secret_digest" TEXT NOT NULL,
  "operation_scope" TEXT NOT NULL,
  "issued_at" TIMESTAMPTZ(6) NOT NULL,
  "expires_at" TIMESTAMPTZ(6) NOT NULL,
  "consumed_at" TIMESTAMPTZ(6),
  "revoked_at" TIMESTAMPTZ(6),
  CONSTRAINT "reauth_grant_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "reauth_grant_scope_check" CHECK (length(operation_scope) BETWEEN 1 AND 80),
  CONSTRAINT "reauth_grant_expiry_check" CHECK (expires_at = issued_at + INTERVAL '300 seconds')
);
CREATE UNIQUE INDEX "reauth_grant_secret_digest_key" ON "reauth_grant"("secret_digest");
CREATE INDEX "reauth_grant_account_id_session_id_idx" ON "reauth_grant"("account_id", "session_id");
ALTER TABLE "reauth_grant" ADD CONSTRAINT "reauth_grant_account_id_fkey"
  FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
ALTER TABLE "reauth_grant" ADD CONSTRAINT "reauth_grant_account_id_session_id_fkey"
  FOREIGN KEY ("account_id", "session_id") REFERENCES "auth_session"("account_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;
