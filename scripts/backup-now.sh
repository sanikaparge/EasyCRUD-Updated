#!/usr/bin/env bash
# Takes a database backup immediately and lists the stored backups
source "$(dirname "$0")/common.sh"
connect_kubectl
JOB="db-backup-manual-$(date +%s)"
kubectl create job -n easycrud --from=cronjob/db-backup "$JOB"
if ! kubectl wait -n easycrud --for=condition=complete "job/$JOB" --timeout=300s; then
  kubectl logs -n easycrud "job/$JOB" --all-containers
  exit 1
fi
kubectl logs -n easycrud "job/$JOB" -c upload
BUCKET=$(kubectl get configmap app-config -n easycrud -o jsonpath='{.data.BACKUP_BUCKET}')
aws s3 ls "s3://$BUCKET/backups/"
