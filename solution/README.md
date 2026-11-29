##### 1. Check Project ID

Run the following command in **Google Cloud Shell**:

```bash
gcloud config get-value project
```

---

##### 2. Create BigQuery Datasets

Create the following datasets in the **same location as your GCS bucket** (e.g., `us-central1`).

| Dataset Name |
|---|
| `bronze` |
| `silver` |
| `gold` |
| `control` |

> **Important:** Check the GCS bucket location in the GCP Console and use the **same location** when creating all datasets.

---

##### 3. Create Control Tables

- Open the SQL file: `solution/main-pipeline/bigquery/bronze_control_tables.sql`
- Run the SQL script in **BigQuery**.
- Before execution, update the **Project ID** and **Control Dataset name**.

**Example:** `vd-learns-hackathon.control_vd_learns`

> **Validation:** Verify that all control tables have been created successfully under the Control Dataset in BigQuery.

---

##### 4. Generate PySpark Script and Config JSON Files

Provide the following existing files and source file details:

| Item | Example |
|---|---|
| Source file | `gs://source-vd-learns/text-files/Day0_Interleaved.txt` |
| Existing PySpark script | `solution/main-pipeline/pyspark/bankevaldb_ingestion.py` |
| Existing JSON config | `solution/main-pipeline/pyspark/config/day0_ingestion_config.json` |

**Instructions:**
- Provide the source file, existing PySpark script, and JSON config file.
- Mention that the **Control Tables structure remains unchanged**.
- Request updated PySpark and JSON config files based on your actual project and dataset details.

**Provide your actual configuration values:**

```json
{
  "project_id": "vd-learns-hackathon",
  "source_system": "BankEvalDB",
  "source_file": "gs://source-vd-learns/text-files/Day0_Interleaved.txt",
  "target_dataset": "bronze_vd_learns",
  "control_dataset": "control_vd_learns",
  "batch_id": "DAY0_BASELINE"
}
```

> **Final Check:** Ensure the generated PySpark script and JSON config use your actual GCP project, GCS bucket, and BigQuery dataset names.

---

##### 5. Upload PySpark Script and Config JSON Files to GCS

- Create a new folder in your existing GCS bucket (or use another bucket).
- Upload both the **PySpark script** and **JSON config file** to that folder.

**Alternatively:**
- Place both files in the Cloud Shell Editor.
- Use the provided shell script to upload them to GCS.

**Reference:** `solution/main-pipeline/dataproc/Editor_to_GCS.sh`

> **Before Execution:** Update the following in `Editor_to_GCS.sh`:
>
> - **Editor Path:** Local path of your PySpark and JSON files in Cloud Shell Editor.
> - **GCS Directory:** Destination GCS bucket and folder path.

Run the updated shell script from **Google Cloud Shell** to upload the files.

> **Validation:** Verify the GCS bucket directory to confirm that both files have been uploaded successfully.

---

##### 6. Identify a Running Dataproc Cluster

Execute the following command in **Google Cloud Shell** to list all running Dataproc clusters in your desired region.

**Reference Script:** `solution/main-pipeline/dataproc/find_running_cluster.sh`

Update the region as required.

```bash
gcloud dataproc clusters list \
    --region=us-central1 \
    --filter="status.state = RUNNING"
```

> **Validation:** Confirm that the desired Dataproc cluster is in the **RUNNING** state before proceeding.

---

##### 7. Submit PySpark Code to the Running Dataproc Cluster

- Submit the PySpark script to a **RUNNING Dataproc cluster**.
- **Reference Script:** `solution/main-pipeline/dataproc/dataproc_run.sh`

Update the following values in the script according to your GCP project:

- **Cluster Name**
- **Config JSON File (GCS path)**
- **Region**
- **Project ID**

If multiple clusters are running, select any suitable cluster.

> **Validation:** Verify that the PySpark job is submitted successfully and check its execution status in Dataproc.

---

##### 8. Validate Bronze Data and Audit Records

**A. Bronze Data Validation**

- Open **BigQuery Studio**.
- Navigate to your Bronze Dataset.
- Verify that all expected Bronze tables have been created successfully.

**1. List all tables in the Bronze Dataset**

```sql
SELECT *
FROM `vd-learns-hackathon.bronze_vd_learns.INFORMATION_SCHEMA.TABLES`;
```

**2. Generate sample-record validation queries for all Bronze tables**

The following query dynamically generates a `SELECT` statement for each Bronze table.

```sql
SELECT
  CONCAT(
    'SELECT * FROM `',
    table_catalog, '.', table_schema, '.', table_name,
    '` LIMIT 5;'
  ) AS query
FROM `vd-learns-hackathon.bronze_vd_learns.INFORMATION_SCHEMA.TABLES`
WHERE table_type = 'BASE TABLE'
ORDER BY table_name;
```

**Execution:**
- Run the above query.
- Copy the generated SQL statements from the `query` column.
- Execute the generated statements to validate sample records from each table.

> **Important:** Update the **Project ID** and **Dataset Name** in the queries according to your actual GCP configuration.

**B. Control Tables Validation**

Verify that audit records have been inserted into the following Control tables:

| Control Table | Validation |
|---|---|
| Batch Audit | Batch execution details and status |
| Entity Audit | Entity-level ingestion details and record counts |
| Quarantine | Records rejected or quarantined during ingestion |

**Reference SQL:** `solution/main-pipeline/dataproc/profiling/control_validation.sql` 

> **Final Check:** Confirm that:
> - All expected Bronze tables have been created.
> - Bronze tables contain the ingested data.
> - Batch Audit and Entity Audit contain the corresponding execution records.
> - Quarantine contains rejected or quarantined records, if any.

---

##### 9. Extract Column Metadata from Bronze Tables

Execute the following SQL script in **BigQuery** to extract column names, data types, and nullability information for all Bronze tables.

```sql
SELECT
    table_name,
    column_name,
    ordinal_position,
    data_type,
    is_nullable
FROM `vd-learns-hackathon.bronze_vd_learns.INFORMATION_SCHEMA.COLUMNS`
ORDER BY
    table_name,
    ordinal_position;
```

**Instructions:**
- Update the **Project ID** and **Dataset Name** according to your GCP configuration.
- Execute the query in BigQuery.
- Share the extracted metadata with **ChatGPT** for generating data validation scripts.

---

##### 10. Generate Bronze Data Validation Scripts

Request ChatGPT to generate the following validation scripts using the **Bronze table metadata** extracted in Step 9:

1. **Record Count Validation** – Validate record counts across Bronze tables.Refer : solution/main-pipeline/dataproc/profiling/bronze_counts_validation.sql
2. **Duplicate Check** – Identify duplicate records based on appropriate business keys.Refer : solution/main-pipeline/dataproc/profiling/bronze_duplicate_check.sql
3. **NULL Validation** – Identify NULL values in columns where they are not expected.Refer : solution/main-pipeline/dataproc/profiling/bronze_nulls_validation.sql


**Execution:**
- Execute the generated SQL scripts in BigQuery.
- Review the results and validate the Bronze data.
- Save the generated scripts for future reference.

> **Important:** Keep these validation scripts as reusable reference scripts for future batches and troubleshooting.
