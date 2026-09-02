-- Current ARES survivor_marks schema aligned with JPA entity com.ares.domain.entity.SurvivorMark

CREATE TABLE IF NOT EXISTS `survivor_marks` (
  `id` bigint NOT NULL AUTO_INCREMENT,
  `mission_id` bigint DEFAULT NULL,
  `robot_id` varchar(255) DEFAULT NULL,
  `detection_confidence` double DEFAULT NULL,
  `detected_at` datetime(6) DEFAULT NULL,
  `heading` double DEFAULT NULL,
  `pos_x` double DEFAULT NULL,
  `pos_y` double DEFAULT NULL,
  `event_id` varchar(128) DEFAULT NULL,
  `object_type` varchar(32) DEFAULT NULL,
  `estimated` bit(1) DEFAULT NULL,
  `location_source` varchar(32) DEFAULT NULL,
  `position_source` varchar(64) DEFAULT NULL,
  `position_measured_at` bigint DEFAULT NULL,
  `frame_width` int DEFAULT NULL,
  `frame_height` int DEFAULT NULL,
  `bbox_x` double DEFAULT NULL,
  `bbox_y` double DEFAULT NULL,
  `bbox_width` double DEFAULT NULL,
  `bbox_height` double DEFAULT NULL,
  PRIMARY KEY (`id`),
  KEY `idx_survivor_marks_mission_id` (`mission_id`),
  KEY `idx_survivor_robot_time` (`robot_id`,`detected_at`),
  UNIQUE KEY `uk_survivor_event_id` (`event_id`),
  CONSTRAINT `fk_survivor_marks_mission` FOREIGN KEY (`mission_id`) REFERENCES `missions` (`id`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;
