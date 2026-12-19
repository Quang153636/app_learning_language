-- CreateTable
CREATE TABLE "notification_preference" (
    "account_id" UUID NOT NULL,
    "learning_enabled" BOOLEAN NOT NULL DEFAULT false,
    "community_enabled" BOOLEAN NOT NULL DEFAULT false,
    "version" INTEGER NOT NULL DEFAULT 1,
    "updated_at" TIMESTAMPTZ(6) NOT NULL,

    CONSTRAINT "notification_preference_pkey" PRIMARY KEY ("account_id")
);

-- CreateTable
CREATE TABLE "notification_inbox" (
    "id" UUID NOT NULL,
    "sequence" BIGSERIAL NOT NULL,
    "recipient_account_id" UUID NOT NULL,
    "kind" TEXT NOT NULL,
    "source_event_key" TEXT NOT NULL,
    "learning_day_id" UUID,
    "environment_id" UUID,
    "target_kind" TEXT,
    "target_id" UUID,
    "summary_key" TEXT,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "read_at" TIMESTAMPTZ(6),
    "invalidated_at" TIMESTAMPTZ(6),

    CONSTRAINT "notification_inbox_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "notification_inbox_sequence_key" ON "notification_inbox"("sequence");

-- CreateIndex
CREATE INDEX "notification_inbox_recipient_account_id_sequence_idx" ON "notification_inbox"("recipient_account_id", "sequence");

-- CreateIndex
CREATE INDEX "notification_inbox_recipient_account_id_kind_created_at_idx" ON "notification_inbox"("recipient_account_id", "kind", "created_at");

-- CreateIndex
CREATE UNIQUE INDEX "notification_inbox_recipient_account_id_source_event_key_key" ON "notification_inbox"("recipient_account_id", "source_event_key");

-- AddForeignKey
ALTER TABLE "notification_preference" ADD CONSTRAINT "notification_preference_account_id_fkey" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "notification_inbox" ADD CONSTRAINT "notification_inbox_recipient_account_id_fkey" FOREIGN KEY ("recipient_account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "notification_inbox" ADD CONSTRAINT "notification_inbox_recipient_environment_fkey" FOREIGN KEY ("recipient_account_id", "environment_id") REFERENCES "learning_environment"("account_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "notification_inbox" ADD CONSTRAINT "notification_inbox_recipient_learning_day_fkey" FOREIGN KEY ("recipient_account_id", "learning_day_id") REFERENCES "learning_day"("account_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;

ALTER TABLE "notification_preference" ADD CONSTRAINT "notification_preference_version_check" CHECK ("version" > 0);
ALTER TABLE "notification_inbox" ADD CONSTRAINT "notification_inbox_kind_check" CHECK ("kind" IN ('SECURITY_ACCOUNT', 'MODERATION', 'LEARNING', 'COMMUNITY'));
ALTER TABLE "notification_inbox" ADD CONSTRAINT "notification_inbox_source_event_key_check" CHECK (length("source_event_key") BETWEEN 1 AND 200);
CREATE UNIQUE INDEX "notification_inbox_one_live_learning_digest_per_day" ON "notification_inbox"("recipient_account_id", "learning_day_id") WHERE "kind" = 'LEARNING' AND "invalidated_at" IS NULL;
