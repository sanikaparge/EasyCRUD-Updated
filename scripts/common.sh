#!/usr/bin/env bash
# Shared settings for the scripts
set -euo pipefail
export MSYS_NO_PATHCONV=1   # stops Git Bash on Windows rewriting arguments
export AWS_PAGER=""
cd "$(dirname "${BASH_SOURCE[0]}")/.."

REGION=ap-south-1
CLUSTER=easycrud

for tool in aws terraform kubectl git curl; do
  command -v "$tool" >/dev/null || { echo "Missing tool: $tool"; exit 1; }
done

ACCOUNT=$(aws sts get-caller-identity --query Account --output text | tr -d '\r')
STATE_BUCKET="easycrud-tfstate-$ACCOUNT"

connect_kubectl() {
  aws eks update-kubeconfig --region "$REGION" --name "$CLUSTER" >/dev/null
}

platform_vars() {
  export TF_VAR_state_bucket="$STATE_BUCKET"
  export TF_VAR_admin_cidr="$(curl -fsS https://checkip.amazonaws.com | tr -d '\r\n')/32"
  export TF_VAR_git_repo_url="$(git config --get remote.origin.url)"
  export TF_VAR_git_branch="$(git rev-parse --abbrev-ref HEAD)"
}

tf_init() {
  terraform -chdir="terraform/$1" init -input=false -backend-config="bucket=$STATE_BUCKET"
}
