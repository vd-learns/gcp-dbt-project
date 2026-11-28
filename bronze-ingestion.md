# BankEvalDB Medallion Pipeline --- Day 0 Bronze Ingestion

## 1. Purpose and scope

This document records the agreed implementation and operating procedure
for the BankEvalDB Day 0 ingestion pipeline on Google Cloud.

The current milestone is **Day 0 ingestion into the Bronze layer**, with
batch and entity audit metadata stored separately in a Control dataset.

This document intentionally excludes the earlier troubleshooting
conversation and records the intended final setup and repeatable steps.

### In scope

-   Read the interleaved Day 0 source file from Google Cloud Storage
    (GCS).
-   Parse the ten BankEvalDB entities using PySpark on Dataproc.
-   Write raw entity data to BigQuery Bronze tables.
-   Store ingestion batch and entity audit records in a separate
    BigQuery Control dataset.
-   Use a stable batch ID to prevent duplicate processing on reruns.
-   Keep configuration external to the PySpark script.

### Not yet in scope

-   Silver transformations, business-rule validation, deduplication and
    upserts.
-   Gold dimensions, facts and reporting KPIs.
-   Cloud Composer orchestration.
-   Day 1 and Day 2 incremental processing.

The agreed layer responsibilities are:

  -----------------------------------------------------------------------
  Layer                               Responsibility
  ----------------------------------- -----------------------------------
  Bronze                              Append-only landing of parsed
                                      source records, preserving source
                                      values and lineage

  Silver                              Data typing, cleansing,
                                      deduplication, business validation,
                                      merge/upsert, referential checks
                                      and rejection reasons

  Gold                                Curated dimensions, facts and
                                      reporting KPIs
  -----------------------------------------------------------------------

Business-quality rules belong in Silver. Bronze should not silently
discard records because of business-rule failures.

------------------------------------------------------------------------

## 2. GCP environment

  ------------------------------------------------------------------------------------------------------------------
  Item                                Value
  ----------------------------------- ------------------------------------------------------------------------------
  GCP project                         `vd-learns-hackathon`

  Project number                      `885204880920`

  Dataproc cluster                    `spark-learning-cluster`

  Dataproc region                     `us-central1`

  Dataproc zone                       `us-central1-a`

  Dataproc VM service account         `885204880920-compute@developer.gserviceaccount.com`

  Source GCS file                     `gs://source-vd-learns/text-files/Day0_Interleaved.txt`

  PySpark script in GCS               `gs://source-vd-learns/pipeline-artifacts/pyspark/bankevaldb_ingestion.py`

  JSON config in GCS                  `gs://source-vd-learns/pipeline-artifacts/config/day0_ingestion_config.json`

  Bronze dataset                      `bronze_vd_learns`

  Control dataset                     `control_vd_learns`
  ------------------------------------------------------------------------------------------------------------------

All execution takes place in GCP. Use Cloud Shell / Cloud Shell Editor
to manage files and submit jobs. The PySpark application runs on the
existing Dataproc cluster; it is not run locally.

------------------------------------------------------------------------

## 3. Source file format

The source is a single interleaved text file. Each entity block follows
this pattern:

1.  `HDR|ENTITY_NAME`
2.  A pipe-delimited header row on the next physical line.
3.  Pipe-delimited data rows.
4.  `FTR|RECORDCOUNT|N`
5.  A blank line may separate entity blocks.

The parser handles the interleaved entity blocks and the multiline
`AddressLine1` field described in the source. The implementation assumes
that a literal pipe character is not escaped inside a field.

### Day 0 baseline record counts

  Entity               Expected records
  ------------------ ------------------
  BRANCHES                            8
  EMPLOYEES                          30
  CUSTOMERS                         368
  ACCOUNTTYPES                        5
  ACCOUNTS                          480
  CARDS                             336
  TRANSACTIONTYPES                   10
  TRANSACTIONS                   12,985
  LOANS                             110
  LOANPAYMENTS                    1,138
  **Total**                  **15,440**

The source footer counts are structural reconciliation checks. A
mismatch should fail the batch rather than silently continuing.

### Important source-field handling

-   Preserve identifiers and account-related values as strings in
    Bronze.
-   In particular, retain leading zeros in `SortCode` and
    `AccountNumber`.
-   Optional fields may be empty, including `EMPLOYEES.ManagerID`,
    `ACCOUNTS.CloseDate` and `TRANSACTIONS.EmployeeID`.
-   `CUSTOMERS.AddressLine1` can span multiple physical lines.
-   Do not apply Silver business validation or business deduplication in
    Bronze.

------------------------------------------------------------------------

## 4. Entity inventory

The ten source entities and their business keys are:

  Entity             Primary key
  ------------------ ---------------------
  BRANCHES           `BranchID`
  EMPLOYEES          `EmployeeID`
  CUSTOMERS          `CustomerID`
  ACCOUNTTYPES       `AccountTypeID`
  ACCOUNTS           `AccountID`
  CARDS              `CardID`
  TRANSACTIONTYPES   `TransactionTypeID`
  TRANSACTIONS       `TransactionID`
  LOANS              `LoanID`
  LOANPAYMENTS       `PaymentID`

The source columns are retained as raw values in Bronze. The
configuration defines the entity metadata and expected structure used by
the ingestion application.

------------------------------------------------------------------------

## 5. Dataset and table organization

The project uses separate datasets for raw business data and pipeline
control metadata.

  -----------------------------------------------------------------------
  Dataset                             Contents
  ----------------------------------- -----------------------------------
  `bronze_vd_learns`                  Ten Bronze entity tables

  `control_vd_learns`                 Batch audit, entity audit and
                                      quarantine/control tables

  `silver_vd_learns`                  Reserved for future Silver models

  `gold_vd_learns`                    Reserved for future Gold models
  -----------------------------------------------------------------------

### Bronze tables

The ten entity tables are named using lowercase entity names:

-   `branches`
-   `employees`
-   `customers`
-   `accounttypes`
-   `accounts`
-   `cards`
-   `transactiontypes`
-   `transactions`
-   `loans`
-   `loanpayments`

Bronze is append-only. It retains parsed source values and ingestion
lineage. It does not select a winning record by business key or merge
updates.

### Control tables

The Control dataset contains:

-   `ingestion_batch_audit` --- one batch-level record tracking the
    overall batch status and counts.
-   `ingestion_entity_audit` --- entity-level processing counts and
    status for each entity in a batch.
-   `ingestion_quarantine` --- reserved for records that need to be
    retained with rejection/error context. Business-rule quarantine is
    primarily a Silver-layer responsibility; this table may remain empty
    during the current Bronze-only milestone.

The audit tables belong in `control_vd_learns`, not in
`bronze_vd_learns`.

------------------------------------------------------------------------

## 6. Ingestion metadata and audit design

The Bronze records carry lineage metadata. The agreed metadata fields
are:

-   `_source_record_number`
-   `_source_system`
-   `_batch_id`
-   `_source_file`
-   `_source_file_fingerprint`
-   `_ingestion_timestamp`
-   `_ingestion_date`

The batch audit schema used during this implementation is:

  Column                       Type
  ---------------------------- -----------
  `batch_id`                   STRING
  `source_system`              STRING
  `source_file`                STRING
  `source_file_fingerprint`    STRING
  `status`                     STRING
  `started_at`                 TIMESTAMP
  `ended_at`                   TIMESTAMP
  `source_record_count`        INT64
  `appended_record_count`      INT64
  `quarantined_record_count`   INT64
  `message`                    STRING

The entity audit table records processing status and counts at entity
level. Use the deployed SQL file as the authoritative definition of its
exact columns.

### File fingerprint

The source file fingerprint is a SHA-256 hash of the source file. It
helps identify the exact file associated with a batch and supports
replay checks.

### Batch ID convention

A batch ID identifies a logical delivery, not an individual attempt.

For the manually operated hackathon flow, use:

  Delivery                     Batch ID
  ---------------------------- --------------------
  Day 0 full baseline          `DAY0_BASELINE`
  Day 1 incremental delivery   `DAY1_INCREMENTAL`
  Day 2 incremental delivery   `DAY2_INCREMENTAL`

Rules:

1.  Reuse the same batch ID when retrying the same logical delivery.
2.  Use a new batch ID for a new delivery.
3.  Do not generate a new batch ID merely because a job failed and needs
    to be retried.
4.  When orchestration is introduced, the orchestrator can supply or
    generate the batch ID.

The manual convention is appropriate for the current hackathon
milestone.

------------------------------------------------------------------------

## 7. Day 0 ingestion behavior

The PySpark application performs the following logical steps:

1.  Load the JSON configuration.
2.  Validate required configuration and entity definitions.
3.  Read the source file from GCS.
4.  Parse the interleaved entity blocks.
5.  Validate structural details, including entity blocks and footer
    record counts.
6.  Build Bronze DataFrames with raw source fields and lineage metadata.
7.  Read the batch audit table in the Control dataset to check whether
    the batch has already succeeded.
8.  If the batch is already marked `SUCCEEDED`, skip the Bronze writes.
9.  Otherwise, write the entity records to their Bronze tables.
10. Write entity-level audit results and the final batch-level status.

The deployed script should resolve the Bronze and Control destinations
independently:

-   Business entity writes → `project_id.bronze_dataset.entity_table`
-   Audit/control reads and writes →
    `project_id.control_dataset.audit_table`

Do not use the Bronze dataset setting to construct audit table names.

### Replay behavior

The successful batch ID is the replay guard.

For example, if `DAY0_BASELINE` is already marked `SUCCEEDED`, rerunning
the same command should log that the batch has already succeeded and
skip the Bronze writes. This protects against appending the Day 0
records twice.

The current implementation parses the source before it checks the
successful-batch status. Therefore, a replay can still spend time
reading and parsing the file before it skips the writes.

### Failure and partial-write consideration

BigQuery writes across ten separate entity tables and audit tables are
not one atomic transaction. If a job fails after some entity writes have
completed, inspect the batch's data and audit state before retrying. Do
not blindly create a new batch ID or assume all entity writes rolled
back.

The audit check is not a distributed lock. Do not run concurrent jobs
using the same batch ID.

------------------------------------------------------------------------

## 8. One-time setup: datasets and tables

Confirm that the datasets exist in the correct project and location:

-   `bronze_vd_learns`
-   `control_vd_learns`

Create the Control audit tables using the project's
`bronze_control_tables.sql` script (the final version should create the
control tables in `control_vd_learns`). If the existing audit tables
were previously created in the Bronze dataset, use the reviewed
migration SQL to create the Control copies and preserve the existing
successful `DAY0_BASELINE` audit record.

**Important:** Do not drop the audit tables or remove the successful Day
0 batch record during migration. The replay guard depends on that
record. Before rerunning Day 0, verify that the Control batch audit
table contains `DAY0_BASELINE` with status `SUCCEEDED`.

Example verification query:

``` sql
SELECT
  batch_id,
  status,
  started_at,
  ended_at,
  source_record_count,
  appended_record_count,
  message
FROM `vd-learns-hackathon.control_vd_learns.ingestion_batch_audit`
WHERE batch_id = 'DAY0_BASELINE';
```

Expected result after a successful migration: one `DAY0_BASELINE` row
with `status = 'SUCCEEDED'`.

If no row is returned, stop and investigate the migration/audit history
before submitting the job. Otherwise, the application may treat the
batch as new and append the baseline again.

------------------------------------------------------------------------

## 9. IAM permissions for the Dataproc service account

The Dataproc VM runs as:

``` text
885204880920-compute@developer.gserviceaccount.com
```

The service account needs permissions for both BigQuery Storage Read API
access and the Control dataset.

### 9.1 BigQuery Read Session User

The audited script reads the audit table through the BigQuery Storage
Read API. The service account needs `roles/bigquery.readSessionUser` at
project scope.

Run in Cloud Shell:

``` bash
gcloud projects add-iam-policy-binding vd-learns-hackathon \
  --member="serviceAccount:885204880920-compute@developer.gserviceaccount.com" \
  --role="roles/bigquery.readSessionUser"
```

### 9.2 BigQuery Data Editor on the Control dataset

The Control dataset is separate from Bronze. Grant the Dataproc service
account BigQuery Data Editor on `control_vd_learns` so it can read table
metadata and write audit records.

In BigQuery SQL, run:

``` sql
GRANT `roles/bigquery.dataEditor`
ON SCHEMA `vd-learns-hackathon.control_vd_learns`
TO "serviceAccount:885204880920-compute@developer.gserviceaccount.com";
```

Alternatively, use BigQuery dataset permissions and add the service
account with the **BigQuery Data Editor** role at the
`control_vd_learns` dataset level.

The previous failure after moving the audit tables to the Control
dataset was:

``` text
Permission bigquery.tables.get denied
```

That showed that the script was resolving `control_vd_learns`, but the
Dataproc service account did not yet have sufficient access to that
dataset (or the table was not present). The dataset-level grant is
required; the project-level Read Session User role does not itself grant
access to the table.

### 9.3 Other permissions

The service account must also have the permissions required to read the
source GCS object and write to the Bronze dataset. Retain the working
permissions already used by the successful Bronze ingestion. If a later
job reports a specific missing permission, grant only the role needed at
the narrowest suitable scope.

Do not add broad project roles without an observed permission
requirement.

------------------------------------------------------------------------

## 10. Cloud Shell project setup and file layout

Use Cloud Shell. The working directory used in this implementation is:

``` bash
cd ~/bankevaldb-pipeline
```

The local Cloud Shell project layout is:

``` text
bankevaldb-pipeline/
├── ingestion/
│   ├── pyspark/
│   │   └── bankevaldb_ingestion.py
│   └── config/
│       └── day0_ingestion_config.json
├── sql/
│   └── bronze_control_tables.sql
└── backups/
    └── day0_successful/
```

The script and config in Cloud Shell are working copies. Dataproc
executes the copies stored in GCS, so changes made in Cloud Shell must
be uploaded before the next Dataproc run.

### Back up the previously successful version

A backup was created before replacing the earlier script/config:

``` bash
cd ~/bankevaldb-pipeline

mkdir -p backups/day0_successful

cp ingestion/pyspark/bankevaldb_ingestion.py \
  backups/day0_successful/bankevaldb_ingestion.py

cp ingestion/config/day0_ingestion_config.json \
  backups/day0_successful/day0_ingestion_config.json

ls -lh backups/day0_successful
```

Keep this backup until the final Control-dataset version has been
validated.

------------------------------------------------------------------------

## 11. Final configuration requirements

The final JSON configuration must contain separate dataset settings. At
minimum, verify that it includes the equivalent of:

``` json
{
  "project_id": "vd-learns-hackathon",
  "target_dataset": "bronze_vd_learns",
  "control_dataset": "control_vd_learns",
  "batch_id": "DAY0_BASELINE"
}
```

The complete configuration also contains the source GCS path, source
system, table names, entity definitions, expected columns/keys and other
parser/validation settings. Keep those detailed entity definitions in
the actual configuration file; do not replace the complete file with the
short example above.

Before uploading, inspect the configuration:

``` bash
python -m json.tool \
  ~/bankevaldb-pipeline/ingestion/config/day0_ingestion_config.json
```

Confirm that:

-   `target_dataset` is `bronze_vd_learns`.
-   `control_dataset` is `control_vd_learns`.
-   `batch_id` is `DAY0_BASELINE`.
-   The source path points to the Day 0 file.
-   All ten entity definitions are present.

------------------------------------------------------------------------

## 12. Deploy the script and configuration to GCS

Upload both files after every change:

``` bash
gcloud storage cp \
  ~/bankevaldb-pipeline/ingestion/pyspark/bankevaldb_ingestion.py \
  gs://source-vd-learns/pipeline-artifacts/pyspark/bankevaldb_ingestion.py

gcloud storage cp \
  ~/bankevaldb-pipeline/ingestion/config/day0_ingestion_config.json \
  gs://source-vd-learns/pipeline-artifacts/config/day0_ingestion_config.json
```

Verify that the objects exist and inspect their updated
timestamps/sizes:

``` bash
gcloud storage ls -l \
  gs://source-vd-learns/pipeline-artifacts/pyspark/bankevaldb_ingestion.py

gcloud storage ls -l \
  gs://source-vd-learns/pipeline-artifacts/config/day0_ingestion_config.json
```

The important operational rule is:

> Editing the Cloud Shell file does not update the GCS object
> automatically. Always upload the final script and config before
> submitting the Dataproc job.

------------------------------------------------------------------------

## 13. Submit the Day 0 Dataproc job

Once the datasets, tables, configuration, GCS deployment and IAM
permissions are ready, submit:

``` bash
gcloud dataproc jobs submit pyspark \
  gs://source-vd-learns/pipeline-artifacts/pyspark/bankevaldb_ingestion.py \
  --cluster=spark-learning-cluster \
  --region=us-central1 \
  --project=vd-learns-hackathon \
  -- \
  --config=gs://source-vd-learns/pipeline-artifacts/config/day0_ingestion_config.json
```

Record the returned Dataproc job ID.

### Check job status

``` bash
gcloud dataproc jobs describe JOB_ID \
  --region=us-central1 \
  --project=vd-learns-hackathon
```

Replace `JOB_ID` with the ID returned by the submit command.

A completed successful job should show:

-   `status.state: DONE`
-   YARN application state `FINISHED`
-   progress `1.0`

`DONE` indicates the Dataproc job has finished; inspect the driver
output/logs as well to confirm that the application completed its
ingestion and audit steps successfully.

------------------------------------------------------------------------

## 14. Expected Day 0 validation

### 14.1 Driver log checks

Confirm that the logs show:

-   Configuration validated for ten entities.
-   All ten entity blocks parsed.
-   The expected record counts listed in Section 3.
-   Total source record count of `15,440`.
-   Bronze writes completed for all ten entities.
-   Entity audit records written.
-   Batch audit status set to `SUCCEEDED`.

For a replay after a successful run, expect a message equivalent to:

``` text
Batch DAY0_BASELINE already succeeded; skipping
```

### 14.2 Bronze row counts

Run in BigQuery:

``` sql
SELECT 'branches' AS table_name, COUNT(*) AS row_count
FROM `vd-learns-hackathon.bronze_vd_learns.branches`
UNION ALL
SELECT 'employees', COUNT(*)
FROM `vd-learns-hackathon.bronze_vd_learns.employees`
UNION ALL
SELECT 'customers', COUNT(*)
FROM `vd-learns-hackathon.bronze_vd_learns.customers`
UNION ALL
SELECT 'accounttypes', COUNT(*)
FROM `vd-learns-hackathon.bronze_vd_learns.accounttypes`
UNION ALL
SELECT 'accounts', COUNT(*)
FROM `vd-learns-hackathon.bronze_vd_learns.accounts`
UNION ALL
SELECT 'cards', COUNT(*)
FROM `vd-learns-hackathon.bronze_vd_learns.cards`
UNION ALL
SELECT 'transactiontypes', COUNT(*)
FROM `vd-learns-hackathon.bronze_vd_learns.transactiontypes`
UNION ALL
SELECT 'transactions', COUNT(*)
FROM `vd-learns-hackathon.bronze_vd_learns.transactions`
UNION ALL
SELECT 'loans', COUNT(*)
FROM `vd-learns-hackathon.bronze_vd_learns.loans`
UNION ALL
SELECT 'loanpayments', COUNT(*)
FROM `vd-learns-hackathon.bronze_vd_learns.loanpayments`;
```

Compare the results with the expected Day 0 counts in Section 3. If the
tables contain records from earlier test runs, compare by `_batch_id`
rather than relying only on total table counts.

Example batch-scoped check (assuming the metadata column exists in the
table):

``` sql
SELECT
  _batch_id,
  COUNT(*) AS row_count
FROM `vd-learns-hackathon.bronze_vd_learns.customers`
GROUP BY _batch_id
ORDER BY _batch_id;
```

### 14.3 Batch audit check

``` sql
SELECT *
FROM `vd-learns-hackathon.control_vd_learns.ingestion_batch_audit`
WHERE batch_id = 'DAY0_BASELINE';
```

Confirm the status is `SUCCEEDED`, the source count is `15,440`, and the
appended count reconciles with the intended Bronze writes.

### 14.4 Entity audit check

``` sql
SELECT *
FROM `vd-learns-hackathon.control_vd_learns.ingestion_entity_audit`
WHERE batch_id = 'DAY0_BASELINE';
```

Confirm that all ten entities have successful entity-level audit records
and that their counts reconcile with the source.

------------------------------------------------------------------------

## 15. Rerun and recovery procedure

### Case A: Batch already succeeded

If `DAY0_BASELINE` is already marked `SUCCEEDED`, resubmit the same
command with the same batch ID. The replay guard should skip Bronze
writes.

Do not change the batch ID to bypass the replay guard.

### Case B: Job failed before any Bronze writes

Correct the configuration, deployment or IAM issue and retry with the
same batch ID. First confirm the audit status and verify that no entity
rows were appended for that batch.

### Case C: Job failed after some entity writes

Because writes to multiple BigQuery tables are not atomic:

1.  Stop and inspect the Dataproc logs.
2.  Query the batch audit and entity audit tables.
3.  Count Bronze rows for the affected `_batch_id` in each entity table.
4.  Determine exactly which entity writes committed.
5.  Clean up only the partial rows for that batch if the recovery plan
    requires a clean retry.
6.  Confirm the batch is not marked `SUCCEEDED`.
7.  Retry with the same logical batch ID.

Do not delete unrelated batches or all Bronze tables as a routine
response to an IAM error.

### Case D: IAM failure

An IAM error occurs before or during a specific BigQuery operation. Use
the exact permission named in the error to identify the missing access
and grant it to the Dataproc VM service account at the narrowest
suitable scope.

For the Control-dataset metadata error encountered in this
implementation, grant `roles/bigquery.dataEditor` on
`control_vd_learns`. The Storage Read API permission
`roles/bigquery.readSessionUser` is a separate requirement.

------------------------------------------------------------------------

## 16. Troubleshooting notes from this implementation

  ---------------------------------------------------------------------------------
  Symptom                                       Meaning / action
  --------------------------------------------- -----------------------------------
  Dataproc cluster `NOT_FOUND`                  Verify cluster name, project and
                                                region. The working cluster is
                                                `spark-learning-cluster` in
                                                `us-central1`.

  `bigquery.readsessions.create` denied         Grant
                                                `roles/bigquery.readSessionUser` to
                                                the Dataproc VM service account at
                                                project scope.

  `bigquery.tables.get` denied on               Grant the service account BigQuery
  `control_vd_learns`                           Data Editor on the Control dataset;
                                                also verify the table exists.

  Audit tables remain empty                     Check that the deployed GCS script
                                                is the audit-enabled version and
                                                that it completed the audit write
                                                steps.

  Script changes do not appear in Dataproc logs The updated Cloud Shell file may
                                                not have been uploaded to the GCS
                                                path used by the job. Upload the
                                                script and config again.

  `DAY0_BASELINE already succeeded; skipping`   Expected replay protection
                                                behavior; the application is
                                                avoiding a second append for that
                                                batch.

  Footer count mismatch                         Treat as a source/structural
                                                parsing failure; investigate the
                                                source block and parser rather than
                                                silently accepting the mismatch.
  ---------------------------------------------------------------------------------

### Important deployment lesson

The Dataproc submit command points to the script in GCS. It does not
execute the similarly named file in the Cloud Shell working directory.
The GCS object is the deployed artifact.

------------------------------------------------------------------------

## 17. What has been demonstrated so far

The following points were observed in the job outputs shared during
implementation:

-   The legacy Day 0 ingestion successfully parsed all ten entities and
    wrote the expected Day 0 counts to Bronze, totaling `15,440`
    records.
-   The earlier deployed script did not contain the batch/entity audit
    persistence functions, which explained why the audit tables remained
    empty after that run.
-   The audit-enabled script was subsequently deployed and reached the
    audit-table read step.
-   The first audited attempt failed because the Dataproc service
    account lacked `bigquery.readsessions.create`; the Read Session User
    role was identified as the required permission.
-   A later run successfully read the batch audit table and reported
    that `DAY0_BASELINE` had already succeeded, demonstrating the
    replay-skip path.
-   After moving audit tables to `control_vd_learns`, the job logs
    confirmed that the configuration resolved the Bronze and Control
    datasets separately and parsed all ten source entities.
-   That latest Control-dataset attempt then failed at the audit-table
    read with `bigquery.tables.get` denied on
    `control_vd_learns.ingestion_batch_audit`.

**Current checkpoint:** the Control-dataset configuration resolution is
evidenced by the logs, but the latest run did not complete because the
Dataproc service account still needed access to the Control dataset (or
the table needed to be verified). Apply the dataset-level IAM grant in
Section 9, verify the migrated `DAY0_BASELINE` success record exists in
the Control audit table, and then rerun. Do not claim the final
Control-dataset Day 0 run is complete until the job logs and BigQuery
audit/row-count checks confirm it.

------------------------------------------------------------------------

## 18. Next implementation milestones

After the Day 0 Bronze and Control-dataset flow is fully validated:

1.  Freeze and back up the working Day 0 PySpark script and
    configuration.
2.  Implement Day 1 and Day 2 source-file configurations with distinct
    batch IDs.
3.  Keep Bronze append-only for each delivery, retaining all source
    versions and batch lineage.
4.  Build Silver models for data typing, cleansing, deduplication,
    business validation, referential integrity and merge/upsert
    behavior.
5.  Add rejected-record details and rejection reasons in the Silver
    processing flow.
6.  Build Gold dimensions, facts and required KPIs.
7.  Add operational orchestration with Cloud Composer only after the
    pipeline components are stable. Composer should orchestrate
    processing; it should not be used to move the source data itself.
