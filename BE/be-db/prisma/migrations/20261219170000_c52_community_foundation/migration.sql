-- CreateTable
CREATE TABLE "profile_policy_action" (
    "id" BIGSERIAL NOT NULL,
    "account_id" UUID NOT NULL,
    "policy_kind" TEXT NOT NULL,
    "policy_version" TEXT NOT NULL,
    "action_kind" TEXT NOT NULL,
    "acted_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "profile_policy_action_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "account_block" (
    "blocker_account_id" UUID NOT NULL,
    "blocked_account_id" UUID NOT NULL,
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "removed_at" TIMESTAMPTZ(6),
    "version" INTEGER NOT NULL DEFAULT 1,

    CONSTRAINT "account_block_pkey" PRIMARY KEY ("blocker_account_id","blocked_account_id")
);

-- CreateTable
CREATE TABLE "community_post" (
    "id" UUID NOT NULL,
    "author_account_id" UUID NOT NULL,
    "origin_environment_id" UUID NOT NULL,
    "language_code" TEXT NOT NULL,
    "title" TEXT,
    "body" TEXT,
    "visibility" TEXT NOT NULL DEFAULT 'PENDING',
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "edited_at" TIMESTAMPTZ(6),
    "deleted_at" TIMESTAMPTZ(6),
    "version" INTEGER NOT NULL DEFAULT 1,

    CONSTRAINT "community_post_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "community_comment" (
    "id" UUID NOT NULL,
    "post_id" UUID NOT NULL,
    "parent_comment_id" UUID,
    "author_account_id" UUID NOT NULL,
    "origin_environment_id" UUID NOT NULL,
    "body" TEXT,
    "visibility" TEXT NOT NULL DEFAULT 'PENDING',
    "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "edited_at" TIMESTAMPTZ(6),
    "deleted_at" TIMESTAMPTZ(6),
    "version" INTEGER NOT NULL DEFAULT 1,

    CONSTRAINT "community_comment_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "community_content_revision" (
    "id" UUID NOT NULL,
    "author_account_id" UUID NOT NULL,
    "origin_environment_id" UUID NOT NULL,
    "post_id" UUID,
    "comment_id" UUID,
    "revision_no" INTEGER NOT NULL,
    "title" TEXT,
    "body" TEXT NOT NULL,
    "media_action" TEXT,
    "status" TEXT NOT NULL DEFAULT 'PENDING',
    "submitted_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "decided_at" TIMESTAMPTZ(6),

    CONSTRAINT "community_content_revision_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "profile_policy_action_account_id_policy_kind_id_idx" ON "profile_policy_action"("account_id", "policy_kind", "id");

-- CreateIndex
CREATE INDEX "account_block_blocked_account_id_removed_at_idx" ON "account_block"("blocked_account_id", "removed_at");

-- CreateIndex
CREATE INDEX "community_post_language_code_visibility_created_at_id_idx" ON "community_post"("language_code", "visibility", "created_at", "id");

-- CreateIndex
CREATE UNIQUE INDEX "community_post_id_author_account_id_origin_environment_id_key" ON "community_post"("id", "author_account_id", "origin_environment_id");

-- CreateIndex
CREATE INDEX "community_comment_post_id_visibility_created_at_id_idx" ON "community_comment"("post_id", "visibility", "created_at", "id");

-- CreateIndex
CREATE UNIQUE INDEX "community_comment_id_author_account_id_origin_environment_i_key" ON "community_comment"("id", "author_account_id", "origin_environment_id");

-- CreateIndex
CREATE UNIQUE INDEX "community_comment_id_post_id_key" ON "community_comment"("id", "post_id");

-- CreateIndex
CREATE UNIQUE INDEX "community_content_revision_post_id_revision_no_key" ON "community_content_revision"("post_id", "revision_no");

-- CreateIndex
CREATE UNIQUE INDEX "community_content_revision_comment_id_revision_no_key" ON "community_content_revision"("comment_id", "revision_no");

-- AddForeignKey
ALTER TABLE "profile_policy_action" ADD CONSTRAINT "profile_policy_action_account_id_fkey" FOREIGN KEY ("account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "account_block" ADD CONSTRAINT "account_block_blocker_account_id_fkey" FOREIGN KEY ("blocker_account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "account_block" ADD CONSTRAINT "account_block_blocked_account_id_fkey" FOREIGN KEY ("blocked_account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "community_post" ADD CONSTRAINT "community_post_author_account_id_fkey" FOREIGN KEY ("author_account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "community_post" ADD CONSTRAINT "community_post_author_account_id_origin_environment_id_fkey" FOREIGN KEY ("author_account_id", "origin_environment_id") REFERENCES "learning_environment"("account_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "community_comment" ADD CONSTRAINT "community_comment_author_account_id_fkey" FOREIGN KEY ("author_account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "community_comment" ADD CONSTRAINT "community_comment_author_account_id_origin_environment_id_fkey" FOREIGN KEY ("author_account_id", "origin_environment_id") REFERENCES "learning_environment"("account_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "community_comment" ADD CONSTRAINT "community_comment_post_id_fkey" FOREIGN KEY ("post_id") REFERENCES "community_post"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "community_comment" ADD CONSTRAINT "community_comment_parent_comment_id_post_id_fkey" FOREIGN KEY ("parent_comment_id", "post_id") REFERENCES "community_comment"("id", "post_id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "community_content_revision" ADD CONSTRAINT "community_content_revision_author_account_id_fkey" FOREIGN KEY ("author_account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "community_content_revision" ADD CONSTRAINT "community_content_revision_author_account_id_origin_enviro_fkey" FOREIGN KEY ("author_account_id", "origin_environment_id") REFERENCES "learning_environment"("account_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "community_content_revision" ADD CONSTRAINT "community_content_revision_post_id_author_account_id_origi_fkey" FOREIGN KEY ("post_id", "author_account_id", "origin_environment_id") REFERENCES "community_post"("id", "author_account_id", "origin_environment_id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "community_content_revision" ADD CONSTRAINT "community_content_revision_comment_id_author_account_id_or_fkey" FOREIGN KEY ("comment_id", "author_account_id", "origin_environment_id") REFERENCES "community_comment"("id", "author_account_id", "origin_environment_id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- C5.2 safety invariants; no public UGC route or moderation decision is enabled.
ALTER TABLE "account_block" ADD CONSTRAINT "account_block_no_self" CHECK ("blocker_account_id" <> "blocked_account_id");
ALTER TABLE "account_block" ADD CONSTRAINT "account_block_positive_version" CHECK ("version" > 0);
ALTER TABLE "profile_policy_action" ADD CONSTRAINT "profile_policy_action_kind" CHECK ("policy_kind" = 'COMMUNITY_RULES' AND "action_kind" IN ('ACCEPT', 'REVOKE'));
ALTER TABLE "community_post" ADD CONSTRAINT "community_post_visibility" CHECK ("visibility" IN ('PENDING', 'VISIBLE', 'HIDDEN', 'DELETED'));
ALTER TABLE "community_post" ADD CONSTRAINT "community_post_public_projection" CHECK ("visibility" <> 'VISIBLE' OR ("title" IS NOT NULL AND "body" IS NOT NULL AND "deleted_at" IS NULL));
ALTER TABLE "community_post" ADD CONSTRAINT "community_post_positive_version" CHECK ("version" > 0);
ALTER TABLE "community_comment" ADD CONSTRAINT "community_comment_visibility" CHECK ("visibility" IN ('PENDING', 'VISIBLE', 'HIDDEN', 'DELETED'));
ALTER TABLE "community_comment" ADD CONSTRAINT "community_comment_public_projection" CHECK ("visibility" <> 'VISIBLE' OR ("body" IS NOT NULL AND "deleted_at" IS NULL));
ALTER TABLE "community_comment" ADD CONSTRAINT "community_comment_positive_version" CHECK ("version" > 0);
ALTER TABLE "community_content_revision" ADD CONSTRAINT "community_revision_exact_target" CHECK (("post_id" IS NOT NULL) <> ("comment_id" IS NOT NULL));
ALTER TABLE "community_content_revision" ADD CONSTRAINT "community_revision_status" CHECK ("status" IN ('PENDING', 'ACCEPTED', 'REJECTED', 'SUPERSEDED'));
ALTER TABLE "community_content_revision" ADD CONSTRAINT "community_revision_number" CHECK ("revision_no" > 0);
CREATE UNIQUE INDEX "community_revision_one_pending_post" ON "community_content_revision"("post_id") WHERE "status" = 'PENDING' AND "post_id" IS NOT NULL;
CREATE UNIQUE INDEX "community_revision_one_pending_comment" ON "community_content_revision"("comment_id") WHERE "status" = 'PENDING' AND "comment_id" IS NOT NULL;
