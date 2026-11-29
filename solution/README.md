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

<badge color="warning">Important</badge> Check the GCS bucket location in the GCP Console and use the **same location** when creating all datasets.

---

##### 3. Create Control Tables

- Open the SQL file: `solution/main-pipeline/bigquery/bronze_control_tables.sql`
- Run the SQL script in **BigQuery**.
- Before execution, update the **Project ID** and **Control Dataset name**.

  **Example:** `vd-learns-hackathon.control_vd_learns`

<badge color="success">Validation</badge> Verify that all control tables have been created successfully under the Control Dataset in BigQuery.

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

<badge color="success">Final Check</badge> Ensure the generated PySpark script and JSON config use your actual GCP project, GCS bucket, and BigQuery dataset names.

---

##### 5. Upload PySpark Script and Config JSON Files to GCS

- Create a new folder in your existing GCS bucket (or use another bucket).
- Upload both the **PySpark script** and **JSON config file** to that folder.

**Alternatively:**
- Place both files in the Cloud Shell Editor.
- Use the provided shell script to upload them to GCS.

**Reference:** `solution/main-pipeline/dataproc/Editor_to_GCS.sh`

<badge color="warning">Before Execution</badge>

Update the following in `Editor_to_GCS.sh`:

- **Editor Path:** Local path of your PySpark and JSON files in Cloud Shell Editor.
- **GCS Directory:** Destination GCS bucket and folder path.

Run the updated shell script from **Google Cloud Shell** to upload the files.

<badge color="success">Validation</badge> Verify the GCS bucket directory to confirm that both files have been uploaded successfully.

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

<badge color="success">Validation</badge> Confirm that the desired Dataproc cluster is in the **RUNNING** state before proceeding.

---

##### 7. Submit PySpark Code to the Running Dataproc Cluster

- Submit the PySpark script to a **RUNNING Dataproc cluster**.
- **Reference Script:** `solution/main-pipeline/dataproc/dataproc_run.sh`
- Update the following values in the script according to your GCP project:
  - **Cluster Name**
  - **Config JSON File (GCS path)**
  - **Region**
  - **Project ID**
- If multiple clusters are running, select any suitable cluster.

<badge color="success">Validation</badge> Verify that the PySpark job is submitted successfully and check its execution status in Dataproc.

---

##### 8. Validate Bronze Data and Audit Records

**Bronze Data Validation**
- Open **BigQuery Studio**.
- Navigate to your Bronze Dataset.
- Verify that all expected Bronze tables have been created successfully.

**Control Tables Validation**

Verify that audit records have been inserted into the following Control tables:

- **Batch Audit** – Batch execution details and status.
- **Entity Audit** – Entity-level ingestion details and record counts.
- **Quarantine** – Records rejected or quarantined during ingestion.

<badge color="success">Final Check</badge> Confirm that Bronze tables contain the ingested data and the Control tables contain the corresponding audit and quarantine records.
