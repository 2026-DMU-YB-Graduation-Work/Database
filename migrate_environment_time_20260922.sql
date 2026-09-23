-- Apply once after migrate_detection_priority_20260917.sql on an existing database.
-- Back up first; MySQL DDL auto-commits. Do not rerun or use --force on failure.
-- Existing V1 snapshots retain their scores and unknown DHT measurement times.
ALTER TABLE `survivor_marks`
  ADD COLUMN `environment_dht_measured_at` bigint DEFAULT NULL;
