#!/usr/bin/env bash
# Usage: bash scripts/restore.sh <backup-file-name>
source "$(dirname "$0")/common.sh"
connect_kubectl
FILE="${1:-}"
if ! [[ "$FILE" =~ ^[A-Za-z0-9._-]+\.sql\.gz$ ]]; then
  BUCKET=$(kubectl get configmap app-config -n easycrud -o jsonpath='{.data.BACKUP_BUCKET}')
  echo "Usage: bash scripts/restore.sh <file>. Available backups:"
  aws s3 ls "s3://$BUCKET/backups/"
  exit 1
fi
read -r -p "Overwrite the database with $FILE? Type yes: " ANSWER
[ "$ANSWER" = yes ] || exit 1
JOB="db-restore-$(date +%s)"
sed -e "s|JOB_NAME|$JOB|" -e "s|BACKUP_FILE|$FILE|" k8s/restore-job.yaml | kubectl apply -n easycrud -f -
if ! kubectl wait -n easycrud --for=condition=complete "job/$JOB" --timeout=300s; then
  kubectl logs -n easycrud "job/$JOB" --all-containers
  exit 1
fi
kubectl logs -n easycrud "job/$JOB" -c restore
