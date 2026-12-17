ALTER TABLE "camera_media" RENAME CONSTRAINT "camera_media_request_fkey" TO "camera_media_request_id_fkey";
ALTER TABLE "camera_request" RENAME CONSTRAINT "camera_request_environment_fkey" TO "camera_request_account_id_environment_id_fkey";
ALTER TABLE "camera_request" RENAME CONSTRAINT "camera_request_session_fkey" TO "camera_request_account_id_origin_session_id_fkey";
ALTER TABLE "detection_candidate" RENAME CONSTRAINT "detection_candidate_request_fkey" TO "detection_candidate_request_id_fkey";
