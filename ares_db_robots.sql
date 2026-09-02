-- Current ARES robots schema aligned with JPA entity com.ares.domain.entity.Robot

CREATE TABLE IF NOT EXISTS `robots` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `robot_key` varchar(255) NOT NULL,
  `video_url` varchar(1000) NOT NULL,
  `status` enum('ONLINE','OFFLINE','ERROR') NOT NULL,
  `usage_status` enum('AVAILABLE','IN_USE') NOT NULL,
  `last_seen_at` datetime(6) DEFAULT NULL,
  `status_reported_at` bigint DEFAULT NULL,
  `hardware_ready` boolean NOT NULL DEFAULT FALSE,
  `status_reason` varchar(200) DEFAULT NULL,
  `movement_inhibited` boolean NOT NULL DEFAULT FALSE,
  `created_at` datetime(6) NOT NULL,
  PRIMARY KEY (`id`),
  UNIQUE KEY `uk_robots_robot_key` (`robot_key`),
  KEY `idx_robots_status_last_seen` (`status`,`last_seen_at`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
