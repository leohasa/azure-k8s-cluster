#!/usr/bin/env bash
set -euo pipefail

if [[ -f .azure-env ]]; then
  # shellcheck disable=SC1091
  source .azure-env
fi

cd terraform
terraform destroy -auto-approve
