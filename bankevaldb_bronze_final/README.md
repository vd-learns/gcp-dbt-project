# BankEvalDB Bronze append-only package

## Contents
- `pyspark/bankevaldb_ingestion.py`
- `config/day0_ingestion_config.json`
- `sql/bronze_control_tables.sql`

## Design
Bronze appends every parsed source record as STRING and adds lineage metadata. It does not filter, deduplicate, quarantine for business DQ, or perform MERGE/UPSERT. Business validation, deduplication, type casting, quarantine, SCD and MERGE belong in dbt Silver.

## Important safety notes
1. Run the SQL setup once before the first use of this version.
2. The setup SQL also adds `_source_file_fingerprint` and `_ingestion_date` to the ten existing raw tables without changing existing rows. Run it before any new ingestion.
3. The existing Day0 load predates the audit table. **Do not rerun DAY0_BASELINE with this script until you seed a SUCCEEDED audit row for the prior successful load** or deliberately clean the existing Day0 data under a controlled plan. Otherwise a rerun could append duplicates.
4. A SUCCEEDED batch is skipped. A STARTED/FAILED batch is blocked by default. After inspecting and removing any partial rows for that batch from all affected Bronze/quarantine/entity-audit tables, rerun with `--confirm-retry-after-cleanup`.
5. BigQuery writes across multiple tables are not atomic. The audit guard prevents blind retries but does not provide a cross-table transaction.
6. SHA-256 fingerprints the exact source text. A reused batch ID with a different file is a configuration error operationally; use a unique batch ID per delivery.
7. This parser is for the current small single-object source and assumes pipe characters are not escaped inside fields. It reconstructs multiline fields by delimiter count.
8. All source rows are retained in Bronze, including duplicate keys and incomplete business fields. Structural parsing/count errors fail the batch rather than silently dropping rows. Business data-quality rules and quarantine belong in Silver.

## Dataproc command
```bash
gcloud dataproc jobs submit pyspark \
  gs://source-vd-learns/pipeline-artifacts/pyspark/bankevaldb_ingestion.py \
  --cluster=spark-learning-cluster --region=us-central1 --project=vd-learns-hackathon \
  -- --config=gs://source-vd-learns/pipeline-artifacts/config/day0_ingestion_config.json
```

For a deliberately approved retry, add `--confirm-retry-after-cleanup` after the config argument.
