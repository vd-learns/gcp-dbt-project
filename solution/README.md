##### 1. Check Project ID
```bash
gcloud config get-value project
```

##### 2. Create BigQuery Datasets

Create the following datasets in the same location as your GCS bucket (e.g., `us-central1`).

- `bronze`
- `silver`
- `gold`
- `control`

**Note:** Check the GCS bucket location in the GCP Console and use the same location when creating all datasets.

##### 3. Create Control tables in Control Dataset
- Run SQL in solution/main-pipeline/bigquery/bronze_control_tables.sql in Bigquery
- Please change Project_Id and Control DataSet names before running.
- Validate if they are created from Dataset Directly.

  
