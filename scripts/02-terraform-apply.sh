#!/usr/bin/env bash
set -euo pipefail

if [[ ! -f .azure-env ]]; then
  echo "ERROR: .azure-env not found. Run scripts/01-bootstrap-azure.sh first." >&2
  exit 1
fi
# shellcheck disable=SC1091
source .azure-env

terraform -chdir=terraform init

RG_NAME="$(awk -F'"' '/resource_group_name/{print $2}' terraform/terraform.tfvars)"
SUBSCRIPTION_ID="$(awk -F'"' '/subscription_id/{print $2}' terraform/terraform.tfvars)"
RG_ID="/subscriptions/${SUBSCRIPTION_ID}/resourceGroups/${RG_NAME}"

if ! terraform -chdir=terraform state show azurerm_resource_group.main >/dev/null 2>&1; then
  terraform -chdir=terraform import azurerm_resource_group.main "$RG_ID"
fi

terraform -chdir=terraform fmt -check -recursive
terraform -chdir=terraform validate
terraform -chdir=terraform plan -out=tfplan
terraform -chdir=terraform apply tfplan
