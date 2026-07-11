#!/usr/bin/env bash
set -euo pipefail

for cmd in az terraform kubectl ssh-keygen; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "ERROR: $cmd is not installed or not in PATH." >&2
    exit 1
  fi
done

az version --output table
terraform version
kubectl version --client
