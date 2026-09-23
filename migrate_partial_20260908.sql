-- One-time migration ONLY for the user schema dump dated 2026-09-08 19:42:54.
-- Stop all backend writers and back up the entire DB first.
-- MySQL DDL commits implicitly: do not rerun after a partial failure; do not use --force.
-- Existing assignments, approval states, legacy mission columns and coordinate columns stay intact.
SET NAMES utf8mb4;

ALTER TABLE `robots`
  ADD COLUMN `video_url` varchar(1000) NULL,
  ADD COLUMN `status_reported_at` bigint NULL,
  ADD COLUMN `hardware_ready` boolean NOT NULL DEFAULT FALSE,
  ADD COLUMN `status_reason` varchar(200) NULL,
  ADD COLUMN `movement_inhibited` boolean NOT NULL DEFAULT TRUE,
  ADD INDEX `idx_robots_status_last_seen` (`status`, `last_seen_at`);

-- Empty video_url means unconfigured: set the real allowed Jetson URL before using video.
-- Preserve existing usage_status. For NULL, conservatively retain active zone/legacy assignments.
UPDATE `robots` r
SET r.`video_url` = '',
    r.`status` = 'OFFLINE',
    r.`status_reason` = 'MIGRATION_REVALIDATION_REQUIRED',
    r.`created_at` = COALESCE(r.`created_at`, CURRENT_TIMESTAMP(6)),
    r.`usage_status` = COALESCE(r.`usage_status`, IF(
      EXISTS (SELECT 1 FROM `zones` z WHERE z.`robot_id` = r.`robot_key` AND z.`status` = 'RUNNING')
      OR EXISTS (SELECT 1 FROM `missions` m WHERE m.`robot_id` = r.`id` AND (m.`status` = 'IN_PROGRESS' OR (m.`status` IS NULL AND m.`ended_at` IS NULL))),
      'IN_USE', 'AVAILABLE'));
ALTER TABLE `robots`
  MODIFY COLUMN `video_url` varchar(1000) NOT NULL,
  MODIFY COLUMN `status` enum('ONLINE','OFFLINE','ERROR') NOT NULL,
  MODIFY COLUMN `usage_status` enum('AVAILABLE','IN_USE') NOT NULL,
  MODIFY COLUMN `created_at` datetime(6) NOT NULL;

ALTER TABLE `users`
  ADD COLUMN `name` varchar(100) NULL,
  ADD COLUMN `phone` varchar(30) NULL,
  ADD COLUMN `rejection_reason` varchar(500) NULL;
-- username is retained in full; the initial display name is limited to its column length.
UPDATE `users` SET `name` = LEFT(`username`, 100), `role` = COALESCE(`role`, 'OPERATOR');
ALTER TABLE `users`
  MODIFY COLUMN `name` varchar(100) NOT NULL,
  MODIFY COLUMN `role` enum('ADMIN','OPERATOR') NOT NULL;

ALTER TABLE `zones`
  ADD COLUMN `last_operator` varchar(255) NULL,
  ADD COLUMN `last_robot_id` varchar(255) NULL,
  ADD INDEX `idx_zones_operator_status_id` (`operator`, `status`, `id`),
  ADD INDEX `idx_zones_robot_status_id` (`robot_id`, `status`, `id`);
-- No historical operator/robot is inferred from current assignments.
UPDATE `missions` SET `status` = IF(`ended_at` IS NULL, 'IN_PROGRESS', 'COMPLETED') WHERE `status` IS NULL;
ALTER TABLE `missions` MODIFY COLUMN `status` enum('IN_PROGRESS','COMPLETED','ABORTED') NOT NULL;

-- Historical robot attribution is unknown; NULL is intentional, as in the legacy migration.
ALTER TABLE `sensor_logs`
  ADD COLUMN `robot_id` varchar(255) NULL,
  ADD UNIQUE INDEX `uk_sensor_robot_time` (`robot_id`, `timestamp`);
-- Fill only missing current coordinates; preserve both versions where they disagree.
UPDATE `sensor_logs` SET `pos_x` = COALESCE(`pos_x`, `posx`), `pos_y` = COALESCE(`pos_y`, `posy`);

ALTER TABLE `survivor_marks`
  CHANGE COLUMN `survival_rate` `legacy_survival_rate` double NULL,
  ADD COLUMN `robot_id` varchar(255) NULL AFTER `mission_id`,
  ADD COLUMN `detection_confidence` double NULL AFTER `legacy_survival_rate`,
  ADD COLUMN `event_id` varchar(128) NULL AFTER `robot_id`,
  ADD COLUMN `object_type` varchar(32) NULL AFTER `event_id`,
  ADD COLUMN `estimated` bit(1) NULL AFTER `object_type`,
  ADD COLUMN `location_source` varchar(32) NULL AFTER `estimated`,
  ADD COLUMN `position_source` varchar(64) NULL AFTER `location_source`,
  ADD COLUMN `position_measured_at` bigint NULL AFTER `position_source`,
  ADD COLUMN `frame_width` int NULL AFTER `position_measured_at`,
  ADD COLUMN `frame_height` int NULL AFTER `frame_width`,
  ADD COLUMN `bbox_x` double NULL AFTER `frame_height`,
  ADD COLUMN `bbox_y` double NULL AFTER `bbox_x`,
  ADD COLUMN `bbox_width` double NULL AFTER `bbox_y`,
  ADD COLUMN `bbox_height` double NULL AFTER `bbox_width`,
  MODIFY COLUMN `mission_id` bigint NULL,
  MODIFY COLUMN `detected_at` datetime(6) NULL,
  ADD INDEX `idx_survivor_marks_mission_id` (`mission_id`),
  ADD INDEX `idx_survivor_robot_time` (`robot_id`, `detected_at`),
  ADD UNIQUE INDEX `uk_survivor_event_id` (`event_id`);

UPDATE `survivor_marks` SET `pos_x` = COALESCE(`pos_x`, `posx`), `pos_y` = COALESCE(`pos_y`, `posy`);
SELECT 'MIGRATION_COMPLETED' AS result;
SELECT `robot_key`, `video_url`, `status`, `hardware_ready`, `movement_inhibited` FROM `robots`;
