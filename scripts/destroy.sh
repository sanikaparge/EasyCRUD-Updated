#!/usr/bin/env bash
# Deletes everything this project created, including the database and its backups.
# The default VPC is kept.
source "$(dirname "$0")/common.sh"

read -r -p "Delete the EasyCRUD cluster, database and backups? Type destroy: " ANSWER
[ "$ANSWER" = destroy ] || exit 1

platform_vars
tf_init infra
tf_init platform

# Skip the platform stack if it was never created (for example after a failed first deploy)
PLATFORM_RESOURCES=$(terraform -chdir=terraform/platform state list)

if aws eks describe-cluster --region "$REGION" --name "$CLUSTER" >/dev/null 2>&1; then
  connect_kubectl
  echo "== Removing load balancers (must happen while the controller is running)"
  if kubectl get namespace easycrud >/dev/null 2>&1; then
    kubectl delete ingress --all -n easycrud --timeout=300s
  fi
  if [ -n "$PLATFORM_RESOURCES" ]; then
    terraform -chdir=terraform/platform destroy -target=kubernetes_ingress_v1.jenkins
    sleep 60
    echo "== Removing Jenkins and add-ons"
    terraform -chdir=terraform/platform destroy
    sleep 60   # lets the Jenkins EBS volume be deleted
  fi
fi

echo "== Removing cluster, database, registry, backup bucket"
terraform -chdir=terraform/infra destroy

echo "Done. The state bucket $STATE_BUCKET is kept; delete it in the S3 console if not needed."
