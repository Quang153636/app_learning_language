-- CreateTable
CREATE TABLE "account" (
    "id" UUID NOT NULL,
    "contact_email" TEXT NOT NULL,
    "contact_email_verified_at" TIMESTAMPTZ(6) NOT NULL,
    "status" TEXT NOT NULL,
    "version" INTEGER NOT NULL DEFAULT 1,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "inaccessible_at" TIMESTAMPTZ(6),

    CONSTRAINT "account_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "learning_environment" (
    "id" UUID NOT NULL,
    "account_id" UUID NOT NULL,
    "language_code" TEXT NOT NULL,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "inaccessible_at" TIMESTAMPTZ(6),
    "version" INTEGER NOT NULL DEFAULT 1,

    CONSTRAINT "learning_environment_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "active_environment" (
    "account_id" UUID NOT NULL,
    "environment_id" UUID,
    "context_version" BIGINT NOT NULL DEFAULT 0,
    "selected_at" TIMESTAMPTZ(6),

    CONSTRAINT "active_environment_pkey" PRIMARY KEY ("account_id")
);

-- CreateTable
CREATE TABLE "environment_goal" (
    "environment_id" UUID NOT NULL,
    "current_goal" INTEGER NOT NULL,
    "pending_goal" INTEGER,
    "pending_from_ordinal" BIGINT,
    "version" INTEGER NOT NULL DEFAULT 1,
    "updated_at" TIMESTAMPTZ(6) NOT NULL,

    CONSTRAINT "environment_goal_pkey" PRIMARY KEY ("environment_id")
);

-- CreateTable
CREATE TABLE "learning_calendar" (
    "account_id" UUID NOT NULL,
    "current_zone" TEXT NOT NULL,
    "pending_zone" TEXT,
    "transition_started_at" TIMESTAMPTZ(6),
    "version" INTEGER NOT NULL DEFAULT 1,

    CONSTRAINT "learning_calendar_pkey" PRIMARY KEY ("account_id")
);

-- CreateTable
CREATE TABLE "operation_receipt" (
    "id" UUID NOT NULL,
    "scope_kind" TEXT NOT NULL,
    "scope_id" TEXT NOT NULL,
    "operation_kind" TEXT NOT NULL,
    "request_key" TEXT NOT NULL,
    "request_digest" TEXT NOT NULL,
    "outcome_ref" TEXT,
    "status" TEXT NOT NULL,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "expires_at" TIMESTAMPTZ(6) NOT NULL,

    CONSTRAINT "operation_receipt_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "learning_environment_account_id_created_at_idx" ON "learning_environment"("account_id", "created_at");

-- CreateIndex
CREATE UNIQUE INDEX "learning_environment_account_id_id_key" ON "learning_environment"("account_id", "id");

-- CreateIndex
CREATE UNIQUE INDEX "operation_receipt_scope_kind_scope_id_operation_kind_reques_key" ON "operation_receipt"("scope_kind", "scope_id", "operation_kind", "request_key");

-- AddForeignKey
ALTER TABLE "learning_environment" ADD CONSTRAINT "learning_environment_account_id_fkey" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "active_environment" ADD CONSTRAINT "active_environment_account_id_fkey" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "active_environment" ADD CONSTRAINT "active_environment_account_id_environment_id_fkey" FOREIGN KEY ("account_id", "environment_id") REFERENCES "learning_environment"("account_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "environment_goal" ADD CONSTRAINT "environment_goal_environment_id_fkey" FOREIGN KEY ("environment_id") REFERENCES "learning_environment"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "learning_calendar" ADD CONSTRAINT "learning_calendar_account_id_fkey" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- C1 owner-reviewed PostgreSQL invariants that Prisma Schema cannot express without preview features.
ALTER TABLE "account" ADD CONSTRAINT "account_status_check"
  CHECK ("status" IN ('ACTIVE', 'SUSPENDED', 'DELETING'));
ALTER TABLE "account" ADD CONSTRAINT "account_version_check" CHECK ("version" >= 1);

ALTER TABLE "learning_environment" ADD CONSTRAINT "learning_environment_language_check"
  CHECK ("language_code" IN ('EN', 'ZH', 'JA', 'KO'));
ALTER TABLE "learning_environment" ADD CONSTRAINT "learning_environment_version_check"
  CHECK ("version" >= 1);
CREATE UNIQUE INDEX "learning_environment_live_account_language_key"
  ON "learning_environment" ("account_id", "language_code")
  WHERE "inaccessible_at" IS NULL;

ALTER TABLE "active_environment" ADD CONSTRAINT "active_environment_context_version_check"
  CHECK ("context_version" >= 0);
ALTER TABLE "active_environment" ADD CONSTRAINT "active_environment_selection_check"
  CHECK (("environment_id" IS NULL AND "selected_at" IS NULL)
      OR ("environment_id" IS NOT NULL AND "selected_at" IS NOT NULL));

ALTER TABLE "environment_goal" ADD CONSTRAINT "environment_goal_current_check"
  CHECK ("current_goal" IN (5, 10, 20));
ALTER TABLE "environment_goal" ADD CONSTRAINT "environment_goal_pending_check"
  CHECK ("pending_goal" IS NULL OR "pending_goal" IN (5, 10, 20));
ALTER TABLE "environment_goal" ADD CONSTRAINT "environment_goal_pending_pair_check"
  CHECK (("pending_goal" IS NULL) = ("pending_from_ordinal" IS NULL));
ALTER TABLE "environment_goal" ADD CONSTRAINT "environment_goal_version_check"
  CHECK ("version" >= 1);

ALTER TABLE "learning_calendar" ADD CONSTRAINT "learning_calendar_zone_check"
  CHECK (length(trim("current_zone")) > 0);
ALTER TABLE "learning_calendar" ADD CONSTRAINT "learning_calendar_version_check"
  CHECK ("version" >= 1);

ALTER TABLE "operation_receipt" ADD CONSTRAINT "operation_receipt_status_check"
  CHECK ("status" IN ('PENDING', 'ACCEPTED', 'FAILED_KNOWN'));
ALTER TABLE "operation_receipt" ADD CONSTRAINT "operation_receipt_expiry_check"
  CHECK ("expires_at" > "created_at");
