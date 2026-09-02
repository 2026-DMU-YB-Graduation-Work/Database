-- ARES 최초 MySQL dump(2026-05-03)를 현재 엔티티 계약으로 올리는 1회성 마이그레이션.
-- 반드시 백업 후 실행한다. 부분 실행 또는 재실행을 지원하지 않는다.
-- 새 데이터베이스에는 이 파일 대신 README에 적힌 개별 스키마 파일을 사용한다.

-- 1. 사용자: 기존 계정은 이미 사용 중이던 계정이므로 승인 상태로 이관한다.
ALTER TABLE `users`
  ADD COLUMN `name` varchar(100) NULL AFTER `password`,
  ADD COLUMN `phone` varchar(30) NULL AFTER `name`,
  ADD COLUMN `approved_at` datetime(6) NULL AFTER `created_at`,
  ADD COLUMN `rejection_reason` varchar(500) NULL AFTER `approved_at`,
  ADD COLUMN `status` enum('PENDING','APPROVED','REJECTED') NULL AFTER `rejection_reason`;

UPDATE `users`
SET `name` = COALESCE(NULLIF(`name`, ''), `username`),
    `role` = COALESCE(`role`, 'OPERATOR'),
    `status` = 'APPROVED',
    `approved_at` = COALESCE(`approved_at`, `created_at`, CURRENT_TIMESTAMP(6));

ALTER TABLE `users`
  MODIFY COLUMN `username` varchar(255) NOT NULL,
  MODIFY COLUMN `name` varchar(100) NOT NULL,
  MODIFY COLUMN `role` enum('ADMIN','OPERATOR') NOT NULL,
  MODIFY COLUMN `created_at` datetime(6) NULL,
  MODIFY COLUMN `status` enum('PENDING','APPROVED','REJECTED') NOT NULL;

-- 2. 로봇: 영상 주소는 배포 환경의 실제 Jetson Nano 주소로 반드시 교체한다.
ALTER TABLE `robots`
  ADD COLUMN `video_url` varchar(1000) NULL AFTER `robot_key`,
  ADD COLUMN `usage_status` enum('AVAILABLE','IN_USE') NULL AFTER `status`,
  ADD COLUMN `status_reported_at` bigint NULL AFTER `last_seen_at`,
  ADD COLUMN `hardware_ready` boolean NOT NULL DEFAULT FALSE AFTER `status_reported_at`,
  ADD COLUMN `status_reason` varchar(200) NULL AFTER `hardware_ready`,
  ADD COLUMN `movement_inhibited` boolean NOT NULL DEFAULT TRUE AFTER `status_reason`;

UPDATE `robots`
SET `video_url` = CONCAT('http://', `robot_key`, ':5001/video_feed')
WHERE `video_url` IS NULL OR `video_url` = '';

UPDATE `robots`
SET `status` = 'OFFLINE',
    `usage_status` = 'AVAILABLE',
    `hardware_ready` = FALSE,
    `status_reason` = 'MIGRATION_REVALIDATION_REQUIRED',
    `created_at` = COALESCE(`created_at`, CURRENT_TIMESTAMP(6));

ALTER TABLE `robots`
  MODIFY COLUMN `robot_key` varchar(255) NOT NULL,
  MODIFY COLUMN `video_url` varchar(1000) NOT NULL,
  MODIFY COLUMN `status` enum('ONLINE','OFFLINE','ERROR') NOT NULL,
  MODIFY COLUMN `usage_status` enum('AVAILABLE','IN_USE') NOT NULL,
  MODIFY COLUMN `last_seen_at` datetime(6) NULL,
  MODIFY COLUMN `created_at` datetime(6) NOT NULL,
  ADD INDEX `idx_robots_status_last_seen` (`status`, `last_seen_at`);

-- 3. 미션과 구역: 과거 mission.robot_id 배정을 zones 행으로 보존한다.
ALTER TABLE `missions`
  ADD COLUMN `sido` varchar(255) NULL AFTER `user_id`,
  ADD COLUMN `sigungu` varchar(255) NULL AFTER `sido`,
  ADD COLUMN `dong` varchar(255) NULL AFTER `sigungu`,
  ADD COLUMN `description` varchar(1000) NULL AFTER `dong`;

UPDATE `missions`
SET `sido` = '기존 데이터',
    `sigungu` = '기존 데이터',
    `dong` = COALESCE(NULLIF(`area_name`, ''), '기존 구역'),
    `description` = COALESCE(NULLIF(`area_name`, ''), '기존 미션'),
    `status` = COALESCE(`status`, IF(`ended_at` IS NULL, 'IN_PROGRESS', 'COMPLETED'));

CREATE TABLE `zones` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `mission_id` bigint NOT NULL,
  `zone_name` varchar(255) NOT NULL,
  `operator` varchar(255) DEFAULT NULL,
  `robot_id` varchar(255) DEFAULT NULL,
  `last_operator` varchar(255) DEFAULT NULL,
  `last_robot_id` varchar(255) DEFAULT NULL,
  `status` enum('READY','RUNNING','COMPLETED','ABORTED') NOT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_zones_mission_id` (`mission_id`),
  KEY `idx_zones_operator_status_id` (`operator`,`status`,`id`),
  KEY `idx_zones_robot_status_id` (`robot_id`,`status`,`id`),
  CONSTRAINT `fk_zones_mission` FOREIGN KEY (`mission_id`) REFERENCES `missions` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;

INSERT INTO `zones` (
  `mission_id`, `zone_name`, `operator`, `robot_id`,
  `last_operator`, `last_robot_id`, `status`
)
SELECT m.`id`,
       COALESCE(NULLIF(m.`area_name`, ''), '기존 구역'),
       IF(m.`status` = 'IN_PROGRESS', u.`username`, NULL),
       IF(m.`status` = 'IN_PROGRESS', r.`robot_key`, NULL),
       u.`username`,
       r.`robot_key`,
       CASE m.`status`
         WHEN 'IN_PROGRESS' THEN 'RUNNING'
         WHEN 'COMPLETED' THEN 'COMPLETED'
         ELSE 'ABORTED'
       END
FROM `missions` m
JOIN `robots` r ON r.`id` = m.`robot_id`
JOIN `users` u ON u.`id` = m.`user_id`;

UPDATE `robots` r
SET r.`usage_status` = IF(
  EXISTS (
    SELECT 1 FROM `zones` z
    WHERE z.`robot_id` = r.`robot_key` AND z.`status` = 'RUNNING'
  ),
  'IN_USE',
  'AVAILABLE'
);

ALTER TABLE `missions`
  DROP FOREIGN KEY `missions_ibfk_1`,
  DROP INDEX `robot_id`,
  DROP COLUMN `robot_id`,
  DROP COLUMN `area_name`,
  MODIFY COLUMN `sido` varchar(255) NOT NULL,
  MODIFY COLUMN `sigungu` varchar(255) NOT NULL,
  MODIFY COLUMN `dong` varchar(255) NOT NULL,
  MODIFY COLUMN `description` varchar(1000) NOT NULL,
  MODIFY COLUMN `started_at` datetime(6) NOT NULL,
  MODIFY COLUMN `ended_at` datetime(6) NULL,
  MODIFY COLUMN `status` enum('IN_PROGRESS','COMPLETED','ABORTED') NOT NULL;

-- 4. 센서 로그: Java 필드의 snake_case 열 이름과 신규 환경 센서를 반영한다.
ALTER TABLE `sensor_logs`
  CHANGE COLUMN `posX` `pos_x` double NULL,
  CHANGE COLUMN `posY` `pos_y` double NULL,
  ADD COLUMN `temperature` double NULL AFTER `pos_y`,
  ADD COLUMN `humidity` double NULL AFTER `temperature`,
  ADD COLUMN `robot_id` varchar(255) NULL AFTER `mission_id`,
  MODIFY COLUMN `mission_id` bigint NULL,
  MODIFY COLUMN `timestamp` datetime(6) NOT NULL,
  DROP INDEX `mission_id`,
  ADD INDEX `idx_mission_time` (`mission_id`, `timestamp`),
  ADD UNIQUE INDEX `uk_sensor_robot_time` (`robot_id`, `timestamp`);

-- 과거 이력은 측정 당시 로봇을 증명할 수 없어 NULL을 유지한다. 신규 애플리케이션 insert는
-- robot_id를 반드시 기록하며, MySQL UNIQUE는 legacy NULL 행의 공존을 허용한다.

-- 5. 사람 탐지: 임의의 생존율은 의료 판단으로 오해되지 않도록 격리한다.
ALTER TABLE `survivor_marks`
  CHANGE COLUMN `survival_rate` `legacy_survival_rate` double NULL,
  CHANGE COLUMN `posX` `pos_x` double NULL,
  CHANGE COLUMN `posY` `pos_y` double NULL,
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
  DROP INDEX `mission_id`,
  ADD INDEX `idx_survivor_marks_mission_id` (`mission_id`),
  ADD INDEX `idx_survivor_robot_time` (`robot_id`, `detected_at`),
  ADD UNIQUE INDEX `uk_survivor_event_id` (`event_id`);
