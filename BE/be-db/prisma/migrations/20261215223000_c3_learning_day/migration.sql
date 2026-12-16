CREATE TABLE "learning_day" (
  "id" UUID NOT NULL,
  "account_id" UUID NOT NULL,
  "ordinal" BIGINT NOT NULL,
  "starts_at" TIMESTAMPTZ(6) NOT NULL,
  "ends_at" TIMESTAMPTZ(6) NOT NULL,
  "zone_name" TEXT NOT NULL,
  "is_transition" BOOLEAN NOT NULL DEFAULT false,
  "calendar_label" TEXT NOT NULL,
  CONSTRAINT "learning_day_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "learning_day_account_id_fkey" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT "learning_day_interval_check" CHECK ("starts_at" < "ends_at"),
  CONSTRAINT "learning_day_ordinal_check" CHECK ("ordinal" >= 1),
  CONSTRAINT "learning_day_label_check" CHECK ("calendar_label" ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$')
);
CREATE UNIQUE INDEX "learning_day_account_id_ordinal_key" ON "learning_day"("account_id", "ordinal");
CREATE UNIQUE INDEX "learning_day_account_id_starts_at_key" ON "learning_day"("account_id", "starts_at");
CREATE INDEX "learning_day_account_id_ends_at_idx" ON "learning_day"("account_id", "ends_at");
CREATE EXTENSION IF NOT EXISTS btree_gist;
ALTER TABLE "learning_day" ADD CONSTRAINT "learning_day_no_overlap"
  EXCLUDE USING gist ("account_id" WITH =, tstzrange("starts_at", "ends_at", '[)') WITH &&);
