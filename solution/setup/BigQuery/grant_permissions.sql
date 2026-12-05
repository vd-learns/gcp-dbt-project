GRANT `roles/bigquery.dataEditor`
ON SCHEMA `dbs-data-ai-ai-core1.hack96_ws03_bronze`
TO "serviceAccount:660110252928-compute@developer.gserviceaccount.com";

GRANT `roles/bigquery.dataEditor`
ON SCHEMA `dbs-data-ai-ai-core1.hack96_ws03_silver`
TO "serviceAccount:660110252928-compute@developer.gserviceaccount.com";

GRANT `roles/bigquery.dataEditor`
ON SCHEMA `dbs-data-ai-ai-core1.hack96_ws03_gold`
TO "serviceAccount:660110252928-compute@developer.gserviceaccount.com";


gcloud projects add-iam-policy-binding dbs-data-ai-ai-core1 \
  --member="serviceAccount:660110252928-compute@developer.gserviceaccount.com" \
  --role="roles/bigquery.jobUser"
