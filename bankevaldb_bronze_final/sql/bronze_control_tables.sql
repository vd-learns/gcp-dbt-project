-- Run once in BigQuery. Keep the existing ten Bronze entity tables intact.
CREATE TABLE IF NOT EXISTS `vd-learns-hackathon.bronze_vd_learns.ingestion_batch_audit` (
  batch_id STRING NOT NULL, source_system STRING, source_file STRING,
  source_file_fingerprint STRING, status STRING, started_at TIMESTAMP, ended_at TIMESTAMP,
  source_record_count INT64, appended_record_count INT64, quarantined_record_count INT64, message STRING
);
CREATE TABLE IF NOT EXISTS `vd-learns-hackathon.bronze_vd_learns.ingestion_entity_audit` (
  batch_id STRING NOT NULL, entity_name STRING NOT NULL, source_count INT64,
  appended_count INT64, quarantined_count INT64, source_file_fingerprint STRING, ingestion_timestamp TIMESTAMP
);
CREATE TABLE IF NOT EXISTS `vd-learns-hackathon.bronze_vd_learns.ingestion_quarantine` (
  entity_name STRING, batch_id STRING, source_file STRING, source_file_fingerprint STRING,
  source_record_number INT64, raw_record_json STRING, reason STRING, quarantine_timestamp TIMESTAMP
);
