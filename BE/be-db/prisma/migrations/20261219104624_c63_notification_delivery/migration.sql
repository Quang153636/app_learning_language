-- CreateTable
CREATE TABLE "notification_delivery" (
    "id" UUID NOT NULL,
    "job_id" UUID NOT NULL,
    "inbox_id" UUID,
    "channel" TEXT NOT NULL,
    "device_binding_id" UUID,
    "binding_token_version" INTEGER,
    "recipient_role" TEXT,
    "destination_ciphertext" BYTEA,
    "destination_digest" TEXT,
    "attempt_count" INTEGER NOT NULL DEFAULT 0,
    "status" TEXT NOT NULL DEFAULT 'PENDING',
    "lease_owner" TEXT,
    "lease_until" TIMESTAMPTZ(6),
    "next_attempt_at" TIMESTAMPTZ(6),
    "sent_at" TIMESTAMPTZ(6),
    "last_error_code" TEXT,

    CONSTRAINT "notification_delivery_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "notification_delivery_status_next_attempt_at_idx" ON "notification_delivery"("status", "next_attempt_at");

-- CreateIndex
CREATE UNIQUE INDEX "notification_delivery_job_id_channel_device_binding_id_key" ON "notification_delivery"("job_id", "channel", "device_binding_id");
CREATE UNIQUE INDEX "notification_delivery_email_identity" ON "notification_delivery"("job_id", "recipient_role", "destination_digest") WHERE "channel" = 'EMAIL';
ALTER TABLE "notification_delivery" ADD CONSTRAINT "notification_delivery_channel_check" CHECK ("channel" IN ('PUSH','EMAIL'));
ALTER TABLE "notification_delivery" ADD CONSTRAINT "notification_delivery_status_check" CHECK ("status" IN ('PENDING','RUNNING','SENT','FAILED','CANCELLED','UNKNOWN'));
ALTER TABLE "notification_delivery" ADD CONSTRAINT "notification_delivery_attempt_check" CHECK ("attempt_count" BETWEEN 0 AND 3);
ALTER TABLE "notification_delivery" ADD CONSTRAINT "notification_delivery_push_shape_check" CHECK (
  "channel" <> 'PUSH' OR ("inbox_id" IS NOT NULL AND "device_binding_id" IS NOT NULL AND "binding_token_version" IS NOT NULL AND "destination_ciphertext" IS NULL)
);

-- AddForeignKey
ALTER TABLE "notification_delivery" ADD CONSTRAINT "notification_delivery_job_id_fkey" FOREIGN KEY ("job_id") REFERENCES "durable_job"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "notification_delivery" ADD CONSTRAINT "notification_delivery_inbox_id_fkey" FOREIGN KEY ("inbox_id") REFERENCES "notification_inbox"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "notification_delivery" ADD CONSTRAINT "notification_delivery_device_binding_id_fkey" FOREIGN KEY ("device_binding_id") REFERENCES "device_push_binding"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
