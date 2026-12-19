CREATE TABLE "community_interaction" (
  "post_id" UUID NOT NULL,
  "actor_account_id" UUID NOT NULL,
  "origin_environment_id" UUID NOT NULL,
  "kind" TEXT NOT NULL,
  "active" BOOLEAN NOT NULL DEFAULT true,
  "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "changed_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "version" INTEGER NOT NULL DEFAULT 1,
  CONSTRAINT "community_interaction_pkey" PRIMARY KEY ("post_id", "actor_account_id", "kind"),
  CONSTRAINT "community_interaction_kind_check" CHECK ("kind" IN ('LIKE', 'BOOKMARK')),
  CONSTRAINT "community_interaction_version_check" CHECK ("version" > 0),
  CONSTRAINT "community_interaction_post_id_fkey" FOREIGN KEY ("post_id") REFERENCES "community_post"("id") ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT "community_interaction_actor_account_id_fkey" FOREIGN KEY ("actor_account_id") REFERENCES "account"("id") ON DELETE RESTRICT ON UPDATE CASCADE,
  CONSTRAINT "community_interaction_actor_account_id_origin_environment_id_fkey" FOREIGN KEY ("actor_account_id", "origin_environment_id") REFERENCES "learning_environment"("account_id", "id") ON DELETE RESTRICT ON UPDATE CASCADE
);
CREATE INDEX "community_interaction_kind_active_changed_at_idx" ON "community_interaction"("kind", "active", "changed_at");
