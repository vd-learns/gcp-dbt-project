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
