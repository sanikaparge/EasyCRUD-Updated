#!/usr/bin/env bash
# Creates everything. Safe to run again.
source "$(dirname "$0")/common.sh"

platform_vars
git ls-remote --exit-code "$TF_VAR_git_repo_url" "refs/heads/$TF_VAR_git_branch" >/dev/null \
  || { echo "Branch $TF_VAR_git_branch was not found on GitHub. Push it first."; exit 1; }

echo "== 1/3 Terraform state bucket: $STATE_BUCKET"
if ! aws s3api head-bucket --bucket "$STATE_BUCKET" 2>/dev/null; then
  aws s3api create-bucket --bucket "$STATE_BUCKET" --region "$REGION" \
    --create-bucket-configuration LocationConstraint="$REGION" >/dev/null
  aws s3api put-bucket-versioning --bucket "$STATE_BUCKET" \
    --versioning-configuration Status=Enabled
fi

echo "== 2/3 Cluster, workers, database, registry, backup bucket"
tf_init infra
terraform -chdir=terraform/infra apply

echo "== 3/3 Load balancer controller, Jenkins, app settings"
tf_init platform
terraform -chdir=terraform/platform apply

connect_kubectl
echo
echo "Jenkins URL (DNS can take a few minutes):"
terraform -chdir=terraform/platform output -raw jenkins_url; echo
echo "User: admin"
echo "Password: run  bash scripts/jenkins-password.sh"
