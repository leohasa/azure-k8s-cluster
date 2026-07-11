#!/usr/bin/env bash
set -euo pipefail

RG_NAME="${RG_NAME:-rg-aks-devops-junction}"
CLUSTER_NAME="${CLUSTER_NAME:-aks-devops-junction}"

az aks get-credentials --resource-group "$RG_NAME" --name "$CLUSTER_NAME" --admin --overwrite-existing
kubectl get nodes -o wide
kubectl apply -f k8s/hello-world.yaml
kubectl rollout status deployment/hello-world -n hello-world --timeout=180s
kubectl get all -n hello-world

echo "Waiting for the public IP..."
for _ in $(seq 1 40); do
  EXTERNAL_IP="$(kubectl get service hello-world -n hello-world -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || true)"
  if [[ -n "$EXTERNAL_IP" ]]; then
    echo "Application URL: http://$EXTERNAL_IP"
    exit 0
  fi
  sleep 10
done

echo "The LoadBalancer is still provisioning. Run:"
echo "kubectl get service hello-world -n hello-world --watch"
