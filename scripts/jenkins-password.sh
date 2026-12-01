#!/usr/bin/env bash
source "$(dirname "$0")/common.sh"
connect_kubectl
kubectl get secret jenkins -n jenkins -o jsonpath='{.data.jenkins-admin-password}' | base64 -d; echo
