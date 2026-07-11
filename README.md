# Azure AKS DevOps Junction

Infraestructura en Azure Kubernetes Service aprovisionada con Terraform y despliegue de una aplicación web "Hola mundo" mediante manifiestos Kubernetes.

## Objetivo

Crear una infraestructura mínima, segura y reproducible en Azure para ejecutar una aplicación web simple en AKS. La solución usa Terraform para crear el Resource Group y el clúster, y Kubernetes para publicar NGINX con HTML personalizado desde un ConfigMap.

## Arquitectura

- Resource Group: `rg-aks-devops-junction`.
- AKS: `aks-devops-junction`, tier `Free`.
- Un node pool Linux para reducir costos.
- Nodo: `Standard_B2ps_v2` en `centralus`.
- Identidad administrada `SystemAssigned` para AKS.
- Azure CNI, Azure Network Policy y Load Balancer Standard.
- OIDC Issuer y Workload Identity habilitados.
- Namespace Kubernetes: `hello-world`.
- Deployment NGINX con una replica.
- Service `LoadBalancer` en puerto 80.

```mermaid
flowchart LR
  User[Usuario / Navegador] --> PublicIP[IP publica del Service]
  PublicIP --> LB[Azure Load Balancer Standard]
  LB --> SVC[Service hello-world]
  SVC --> POD[Pod NGINX]
  CM[ConfigMap HTML] --> POD
  TF[Terraform] --> RG[Resource Group]
  TF --> AKS[AKS]
  AKS --> NODE[Node pool Linux 1 nodo]
  NODE --> POD
```

## Requisitos

- Suscripcion activa de Azure.
- Permisos para crear Resource Groups, service principals, asignaciones RBAC y AKS.
- Azure CLI, Terraform, kubectl, Git, OpenSSH, jq, Python 3 y Bash.
- Sesion iniciada con `az login`.

## Estructura

```text
.
|-- k8s/
|   `-- hello-world.yaml
|-- scripts/
|   |-- 00-check-prerequisites.sh
|   |-- 01-bootstrap-azure.sh
|   |-- 02-terraform-apply.sh
|   |-- 03-deploy-app.sh
|   `-- 04-destroy.sh
|-- terraform/
|   |-- main.tf
|   |-- outputs.tf
|   |-- terraform.tfvars.example
|   |-- variables.tf
|   `-- versions.tf
|-- .gitignore
`-- README.md
```

## Autenticacion

El script `scripts/01-bootstrap-azure.sh` crea o reutiliza el service principal `sp-aks-devops-junction-tf` y le asigna `Contributor` solo sobre el Resource Group del proyecto.

Terraform usa las variables `ARM_*` generadas en `.azure-env`, archivo local ignorado por Git y protegido con permisos `600`.

## Despliegue

Validar herramientas requeridas:

```bash
./scripts/00-check-prerequisites.sh
az account show --query "{Subscription:name,SubscriptionId:id,TenantId:tenantId,User:user.name}" -o yaml
```

Preparar credenciales locales y variables de Terraform:

```bash
./scripts/01-bootstrap-azure.sh
source .azure-env
```

Aprovisionar infraestructura:

```bash
./scripts/02-terraform-apply.sh
```

El script inicializa Terraform, importa el Resource Group existente al estado cuando sea necesario, valida el codigo, genera el plan y aplica los cambios.

## Validacion de AKS

```bash
az aks get-credentials \
  --resource-group rg-aks-devops-junction \
  --name aks-devops-junction \
  --admin \
  --overwrite-existing

kubectl cluster-info
kubectl get nodes -o wide
```

## Despliegue de la aplicacion

```bash
./scripts/03-deploy-app.sh
```

Comandos equivalentes:

```bash
kubectl apply -f k8s/hello-world.yaml
kubectl rollout status deployment/hello-world -n hello-world --timeout=300s
kubectl get deployment,pods,service -n hello-world -o wide
```

Obtener y probar la URL publica:

```bash
EXTERNAL_IP="$(kubectl get service hello-world -n hello-world -o jsonpath='{.status.loadBalancer.ingress[0].ip}')"
curl --fail --show-error --silent "http://${EXTERNAL_IP}"
curl -I "http://${EXTERNAL_IP}"
```

## Seguridad

- No subir `.azure-env`, `terraform/terraform.tfvars`, `terraform/tfplan`, estados de Terraform ni kubeconfigs sensibles.
- No imprimir ni compartir `ARM_CLIENT_SECRET`.
- El service principal debe tener `Contributor` solo sobre `rg-aks-devops-junction`.
- No asignar `Owner` al service principal.
- Evitar mostrar outputs sensibles como `kube_admin_config_raw`.

## Costos

AKS tier `Free` no cobra el plano de control, pero si pueden generar costo el nodo `Standard_B2ps_v2`, discos administrados, IP publica, Load Balancer Standard, red y almacenamiento asociado.

## Limpieza

Destruir la infraestructura cuando ya no se necesite:

```bash
source .azure-env
./scripts/04-destroy.sh
```

Eliminar el service principal si ya no se va a utilizar:

```bash
az ad sp delete --id "$ARM_CLIENT_ID"
rm -f .azure-env
```
