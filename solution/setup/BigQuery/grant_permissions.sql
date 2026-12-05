GRANT `roles/bigquery.dataEditor`
ON SCHEMA `dbs-data-ai-ai-core1`.hack96_ws03_bronze
TO "serviceAccount:885204880920-compute@developer.gserviceaccount.com";

GRANT `roles/bigquery.dataEditor`
ON SCHEMA `dbs-data-ai-ai-core1`.hack96_ws03_gold
TO "serviceAccount:885204880920-compute@developer.gserviceaccount.com";

GRANT `roles/bigquery.dataEditor`
ON SCHEMA `dbs-data-ai-ai-core1`.hack96_ws03_silver
TO "serviceAccount:885204880920-compute@developer.gserviceaccount.com";
