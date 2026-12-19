-- CreateTable
CREATE TABLE "device_push_binding" (
    "id" UUID NOT NULL,
    "account_id" UUID NOT NULL,
    "session_id" UUID NOT NULL,
    "device_key" UUID NOT NULL,
    "push_address_ciphertext" BYTEA NOT NULL,
    "push_address_digest" TEXT NOT NULL,
    "token_version" INTEGER NOT NULL DEFAULT 1,
    "os_permission_reported" BOOLEAN NOT NULL,
    "permission_reported_at" TIMESTAMPTZ(6),
    "valid_at" TIMESTAMPTZ(6) NOT NULL,
    "invalidated_at" TIMESTAMPTZ(6),

    CONSTRAINT "device_push_binding_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "device_push_binding_account_id_session_id_invalidated_at_idx" ON "device_push_binding"("account_id", "session_id", "invalidated_at");

-- CreateIndex
CREATE UNIQUE INDEX "device_push_binding_account_id_device_key_key" ON "device_push_binding"("account_id", "device_key");

CREATE UNIQUE INDEX "device_push_binding_live_device_key" ON "device_push_binding"("device_key") WHERE "invalidated_at" IS NULL;
CREATE UNIQUE INDEX "device_push_binding_live_token_digest" ON "device_push_binding"("push_address_digest") WHERE "invalidated_at" IS NULL;
ALTER TABLE "device_push_binding" ADD CONSTRAINT "device_push_binding_version_check" CHECK ("token_version" > 0);
ALTER TABLE "device_push_binding" ADD CONSTRAINT "device_push_binding_ciphertext_check" CHECK ("invalidated_at" IS NOT NULL OR octet_length("push_address_ciphertext") >= 28);

-- AddForeignKey
ALTER TABLE "device_push_binding" ADD CONSTRAINT "device_push_binding_account_id_fkey" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "device_push_binding" ADD CONSTRAINT "device_push_binding_account_id_session_id_fkey" FOREIGN KEY ("account_id", "session_id") REFERENCES "auth_session"("account_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;
