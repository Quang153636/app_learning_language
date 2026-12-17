CREATE TABLE "camera_media" (
  "id" UUID NOT NULL,
  "request_id" UUID NOT NULL,
  "variant" TEXT NOT NULL,
  "private_object_key" TEXT NOT NULL,
  "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "delete_due_at" TIMESTAMPTZ(6) NOT NULL,
  "deleted_at" TIMESTAMPTZ(6),
  CONSTRAINT "camera_media_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "camera_media_request_fkey" FOREIGN KEY ("request_id") REFERENCES "camera_request"("id") ON DELETE RESTRICT ON UPDATE CASCADE
);
CREATE UNIQUE INDEX "camera_media_private_object_key_key" ON "camera_media"("private_object_key");
CREATE UNIQUE INDEX "camera_media_request_id_variant_key" ON "camera_media"("request_id", "variant");
CREATE INDEX "camera_media_delete_due_at_deleted_at_idx" ON "camera_media"("delete_due_at", "deleted_at");

CREATE TABLE "detection_candidate" (
  "id" UUID NOT NULL,
  "request_id" UUID NOT NULL,
  "instance_order" INTEGER NOT NULL,
  "instance_key" TEXT NOT NULL,
  "label" TEXT NOT NULL,
  "box_x1" DOUBLE PRECISION NOT NULL,
  "box_y1" DOUBLE PRECISION NOT NULL,
  "box_x2" DOUBLE PRECISION NOT NULL,
  "box_y2" DOUBLE PRECISION NOT NULL,
  "uncertainty" TEXT NOT NULL,
  "created_at" TIMESTAMPTZ(6) NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "detection_candidate_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "detection_candidate_box_check" CHECK (box_x1 >= 0 AND box_y1 >= 0 AND box_x2 <= 1 AND box_y2 <= 1 AND box_x1 < box_x2 AND box_y1 < box_y2),
  CONSTRAINT "detection_candidate_request_fkey" FOREIGN KEY ("request_id") REFERENCES "camera_request"("id") ON DELETE RESTRICT ON UPDATE CASCADE
);
CREATE UNIQUE INDEX "detection_candidate_request_id_instance_order_key" ON "detection_candidate"("request_id", "instance_order");
CREATE UNIQUE INDEX "detection_candidate_request_id_instance_key_key" ON "detection_candidate"("request_id", "instance_key");
CREATE INDEX "detection_candidate_request_id_idx" ON "detection_candidate"("request_id");

INSERT INTO "camera_media" ("id", "request_id", "variant", "private_object_key", "created_at", "delete_due_at")
SELECT "id", "id", 'ORIENTED', "image_key", "received_at", "cleanup_due_at" FROM "camera_request" WHERE "image_key" IS NOT NULL;

INSERT INTO "detection_candidate" ("id", "request_id", "instance_order", "instance_key", "label", "box_x1", "box_y1", "box_x2", "box_y2", "uncertainty")
SELECT md5(c.id::text || ':' || (e.value ->> 'instanceId'))::uuid, c.id,
  e.ordinality::integer, e.value ->> 'instanceId', e.value ->> 'label',
  (e.value -> 'box' ->> 'x1')::double precision,
  (e.value -> 'box' ->> 'y1')::double precision,
  (e.value -> 'box' ->> 'x2')::double precision,
  (e.value -> 'box' ->> 'y2')::double precision,
  e.value ->> 'uncertainty'
FROM "camera_request" c, jsonb_array_elements(c."candidates") WITH ORDINALITY e(value, ordinality)
WHERE c."candidates" IS NOT NULL AND jsonb_typeof(c."candidates") = 'array';

DROP INDEX "camera_request_cleanup_due_at_cleaned_at_idx";
CREATE INDEX "camera_request_cleanup_due_at_idx" ON "camera_request"("cleanup_due_at");
ALTER TABLE "camera_request" DROP COLUMN "image_key", DROP COLUMN "candidates", DROP COLUMN "cleaned_at";
