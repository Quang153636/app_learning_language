-- CreateTable
CREATE TABLE "vocabulary_item" (
    "id" UUID NOT NULL,
    "account_id" UUID NOT NULL,
    "environment_id" UUID NOT NULL,
    "term" TEXT,
    "term_key" TEXT,
    "reading_text" TEXT,
    "reading_kind" TEXT,
    "part_of_speech" TEXT,
    "meaning_vi" TEXT,
    "example_target" TEXT,
    "example_vi" TEXT,
    "audio_object_key" TEXT,
    "audio_content_version" INTEGER,
    "source_label" TEXT,
    "content_version" INTEGER NOT NULL DEFAULT 1,
    "material_version" INTEGER NOT NULL DEFAULT 1,
    "saved_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(6) NOT NULL,
    "deleted_at" TIMESTAMPTZ(6),

    CONSTRAINT "vocabulary_item_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "collection" (
    "id" UUID NOT NULL,
    "account_id" UUID NOT NULL,
    "environment_id" UUID NOT NULL,
    "name" TEXT,
    "name_key" TEXT,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ(6) NOT NULL,
    "deleted_at" TIMESTAMPTZ(6),
    "version" INTEGER NOT NULL DEFAULT 1,

    CONSTRAINT "collection_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "collection_membership" (
    "collection_id" UUID NOT NULL,
    "vocabulary_item_id" UUID NOT NULL,
    "environment_id" UUID NOT NULL,
    "added_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "collection_membership_pkey" PRIMARY KEY ("collection_id","vocabulary_item_id")
);

-- CreateIndex
CREATE INDEX "vocabulary_item_environment_id_saved_at_id_idx" ON "vocabulary_item"("environment_id", "saved_at", "id");

-- CreateIndex
CREATE INDEX "vocabulary_item_environment_id_term_key_idx" ON "vocabulary_item"("environment_id", "term_key");

-- CreateIndex
CREATE UNIQUE INDEX "vocabulary_item_environment_id_id_key" ON "vocabulary_item"("environment_id", "id");

-- CreateIndex
CREATE INDEX "collection_environment_id_created_at_id_idx" ON "collection"("environment_id", "created_at", "id");

-- CreateIndex
CREATE UNIQUE INDEX "collection_environment_id_id_key" ON "collection"("environment_id", "id");

-- CreateIndex
CREATE INDEX "collection_membership_vocabulary_item_id_collection_id_idx" ON "collection_membership"("vocabulary_item_id", "collection_id");

-- AddForeignKey
ALTER TABLE "vocabulary_item" ADD CONSTRAINT "vocabulary_item_account_id_fkey" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "vocabulary_item" ADD CONSTRAINT "vocabulary_item_account_id_environment_id_fkey" FOREIGN KEY ("account_id", "environment_id") REFERENCES "learning_environment"("account_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "collection" ADD CONSTRAINT "collection_account_id_fkey" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "collection" ADD CONSTRAINT "collection_account_id_environment_id_fkey" FOREIGN KEY ("account_id", "environment_id") REFERENCES "learning_environment"("account_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "collection_membership" ADD CONSTRAINT "collection_membership_environment_id_collection_id_fkey" FOREIGN KEY ("environment_id", "collection_id") REFERENCES "collection"("environment_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "collection_membership" ADD CONSTRAINT "collection_membership_environment_id_vocabulary_item_id_fkey" FOREIGN KEY ("environment_id", "vocabulary_item_id") REFERENCES "vocabulary_item"("environment_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "collection_membership" ADD CONSTRAINT "collection_membership_environment_id_fkey" FOREIGN KEY ("environment_id") REFERENCES "learning_environment"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- C2 live-row and same-environment invariants reviewed against B5 DB-09.
ALTER TABLE "vocabulary_item" ADD CONSTRAINT "vocabulary_item_versions_check"
  CHECK ("content_version" >= 1 AND "material_version" >= 1);
ALTER TABLE "vocabulary_item" ADD CONSTRAINT "vocabulary_item_live_content_check"
  CHECK ("deleted_at" IS NOT NULL OR
    (nullif(btrim("term"), '') IS NOT NULL AND nullif(btrim("term_key"), '') IS NOT NULL
     AND nullif(btrim("meaning_vi"), '') IS NOT NULL
     AND nullif(btrim("example_target"), '') IS NOT NULL
     AND nullif(btrim("example_vi"), '') IS NOT NULL));
ALTER TABLE "vocabulary_item" ADD CONSTRAINT "vocabulary_item_audio_version_check"
  CHECK ("audio_object_key" IS NULL OR "audio_content_version" = "content_version");

ALTER TABLE "collection" ADD CONSTRAINT "collection_version_check" CHECK ("version" >= 1);
ALTER TABLE "collection" ADD CONSTRAINT "collection_live_name_check"
  CHECK ("deleted_at" IS NOT NULL OR
    (nullif(btrim("name"), '') IS NOT NULL AND nullif(btrim("name_key"), '') IS NOT NULL));
CREATE UNIQUE INDEX "collection_live_environment_name_key"
  ON "collection" ("environment_id", "name_key")
  WHERE "deleted_at" IS NULL;
