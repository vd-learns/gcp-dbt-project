# Find running DataProc Cluster
#gcloud dataproc clusters list --region=us-central1 --filter="status.state = RUNNING"

# Copy ingestion file from Editor to Bucket
#gcloud storage cp \
#  ~/bankevaldb-pipeline/ingestion/pyspark/bankevaldb_ingestion.py \
#  gs://source-vd-learns/pipeline-artifacts/pyspark/bankevaldb_ingestion.py


# Copy json file from Editor to Bucket
#gcloud storage cp \
#  ~/bankevaldb-pipeline/ingestion/config/day0_ingestion_config.json \
#  gs://source-vd-learns/pipeline-artifacts/config/day0_ingestion_config.json


# Submit Pyspark file (.py) ito running DataProc Cluster to move data from GCS to Bigquery
gcloud dataproc jobs submit pyspark \
  gs://source-vd-learns/pipeline-artifacts/pyspark/bankevaldb_ingestion.py \
  --cluster=spark-learning-cluster \
  --region=us-central1 \
  --project=vd-learns-hackathon \
  -- \
  --config=gs://source-vd-learns/pipeline-artifacts/config/day0_ingestion_config.json