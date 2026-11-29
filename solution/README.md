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

<text-placeholder />

**Important:** Check the GCS bucket location in the GCP Console and use the **same location** when creating all datasets.

---

##### 3. Create Control Tables

- Open the SQL file:  
  `solution/main-pipeline/bigquery/bronze_control_tables.sql`
- Run the SQL script in **BigQuery**.
- Before execution, update the **Project ID** and **Control Dataset name**.

  Example: `vd-learns-hackathon.control_vd_learns`

**Validation:** Verify that all control tables have been created successfully under the Control Dataset in BigQuery.
