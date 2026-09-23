-- Additive migration for an existing current survivor_marks table.
-- Apply once after a verified backup and before deploying the new backend.
-- MySQL DDL auto-commits. Do not rerun or use --force on failure.
-- Historical detections have no trustworthy environment snapshot; leave all new columns NULL.
ALTER TABLE `survivor_marks`
  ADD COLUMN `priority_score` double DEFAULT NULL,
  ADD COLUMN `priority_status` varchar(16) DEFAULT NULL,
  ADD COLUMN `priority_reason` varchar(64) DEFAULT NULL,
  ADD COLUMN `priority_model` varchar(64) DEFAULT NULL,
  ADD COLUMN `environment_temperature` double DEFAULT NULL,
  ADD COLUMN `environment_humidity` double DEFAULT NULL,
  ADD COLUMN `environment_gas_level` double DEFAULT NULL,
  ADD COLUMN `environment_gas_unit` varchar(16) DEFAULT NULL,
  ADD COLUMN `environment_measured_at` bigint DEFAULT NULL;
