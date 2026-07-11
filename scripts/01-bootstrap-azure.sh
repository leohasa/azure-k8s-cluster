#!/usr/bin/env bash
set -euo pipefail

RG_NAME="${RG_NAME:-rg-aks-devops-junction}"
LOCATION="${LOCATION:-centralus}"
SP_NAME="${SP_NAME:-sp-aks-devops-junction-tf}"
SSH_KEY_PATH="${SSH_KEY_PATH:-$HOME/.ssh/aks_devops_junction}"
CLUSTER_NAME="${CLUSTER_NAME:-aks-devops-junction}"
DNS_PREFIX="${DNS_PREFIX:-aksdevopsjunction}"
NODE_COUNT="${NODE_COUNT:-1}"
VM_SIZE="${VM_SIZE:-Standard_B2ps_v2}"

az account show >/dev/null 2>&1 || az login
SUBSCRIPTION_ID="$(az account show --query id -o tsv)"
TENANT_ID="$(az account show --query tenantId -o tsv)"
SCOPE="/subscriptions/${SUBSCRIPTION_ID}/resourceGroups/${RG_NAME}"

echo "Active subscription: $(az account show --query name -o tsv)"
echo "Resource group: ${RG_NAME}"
echo "Location: ${LOCATION}"
echo "Node VM size: ${VM_SIZE}"

az group create --name "$RG_NAME" --location "$LOCATION" --tags project=cloud-integrations-module-4 environment=lab managed_by=terraform >/dev/null

if [[ ! -f "$SSH_KEY_PATH" ]]; then
  ssh-keygen -t rsa -b 4096 -f "$SSH_KEY_PATH" -N "" >/dev/null
fi

CLIENT_ID="$(az ad sp list --display-name "$SP_NAME" --query '[0].appId' -o tsv)"

if [[ -z "$CLIENT_ID" ]]; then
  SP_JSON="$(az ad sp create-for-rbac --name "$SP_NAME" --skip-assignment --output json)"
  CLIENT_ID="$(printf '%s' "$SP_JSON" | python3 -c 'import json,sys; print(json.load(sys.stdin)["appId"])')"
  CLIENT_SECRET="$(printf '%s' "$SP_JSON" | python3 -c 'import json,sys; print(json.load(sys.stdin)["password"])')"
else
  SP_JSON="$(az ad sp credential reset --id "$CLIENT_ID" --append --output json)"
  CLIENT_SECRET="$(printf '%s' "$SP_JSON" | python3 -c 'import json,sys; print(json.load(sys.stdin)["password"])')"
fi

if ! az role assignment list --assignee "$CLIENT_ID" --scope "$SCOPE" --query "[?roleDefinitionName=='Contributor'] | length(@)" -o tsv | grep -qx '[1-9][0-9]*'; then
  az role assignment create --assignee "$CLIENT_ID" --role Contributor --scope "$SCOPE" >/dev/null
fi

SUBSCRIPTION_SCOPE="/subscriptions/${SUBSCRIPTION_ID}"
if az role assignment list --assignee "$CLIENT_ID" --scope "$SUBSCRIPTION_SCOPE" --query "[?roleDefinitionName=='Owner'] | length(@)" -o tsv | grep -qx '[1-9][0-9]*'; then
  echo "WARNING: service principal has Owner at subscription scope. Remove it before using this for the lab." >&2
  exit 1
fi

cat > .azure-env <<ENV
export ARM_SUBSCRIPTION_ID='$SUBSCRIPTION_ID'
export ARM_TENANT_ID='$TENANT_ID'
export ARM_CLIENT_ID='$CLIENT_ID'
export ARM_CLIENT_SECRET='$CLIENT_SECRET'
ENV
chmod 600 .azure-env

cat > terraform/terraform.tfvars <<TFVARS
subscription_id      = "$SUBSCRIPTION_ID"
resource_group_name  = "$RG_NAME"
location             = "$LOCATION"
cluster_name         = "$CLUSTER_NAME"
dns_prefix           = "$DNS_PREFIX"
node_count           = $NODE_COUNT
vm_size              = "$VM_SIZE"
ssh_public_key_path  = "$SSH_KEY_PATH.pub"
TFVARS

echo "Bootstrap complete."
echo "Credentials were saved locally in .azure-env (gitignored)."
echo "Next: source .azure-env && ./scripts/02-terraform-apply.sh"
