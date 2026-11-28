#gcloud storage cp \
#  ~/bankevaldb-pipeline/ingestion/pyspark/bankevaldb_ingestion.py \
#  gs://source-vd-learns/pipeline-artifacts/pyspark/bankevaldb_ingestion.py

#gcloud storage cp \
#  ~/bankevaldb-pipeline/ingestion/config/day0_ingestion_config.json \
#  gs://source-vd-learns/pipeline-artifacts/config/day0_ingestion_config.json


gcloud dataproc jobs submit pyspark \
  gs://source-vd-learns/pipeline-artifacts/pyspark/bankevaldb_ingestion.py \
  --cluster=spark-learning-cluster \
  --region=us-central1 \
  --project=vd-learns-hackathon \
  -- \
  --config=gs://source-vd-learns/pipeline-artifacts/config/day0_ingestion_config.json