#!/usr/bin/env bash
set -euo pipefail

# Run in Azure Cloud Shell (Bash) after `az login`, or from a local shell with Azure CLI.
: "${AZURE_SUBSCRIPTION_ID:?Set AZURE_SUBSCRIPTION_ID first}"

LOCATION="${LOCATION:-australiaeast}"
RESOURCE_GROUP="${RESOURCE_GROUP:-rg-aks-cicd-demo}"
AKS_CLUSTER_NAME="${AKS_CLUSTER_NAME:-aks-cicd-demo}"
K8S_NAMESPACE="${K8S_NAMESPACE:-aks-cicd-demo}"
NODE_VM_SIZE="${NODE_VM_SIZE:-Standard_B2s}"

# ACR names must be globally unique, lowercase, and contain only letters and numbers.
if [[ -z "${ACR_NAME:-}" ]]; then
  SUFFIX="$(printf '%06d' $((RANDOM % 1000000)))"
  ACR_NAME="akscicddemo${SUFFIX}"
fi

az account set --subscription "${AZURE_SUBSCRIPTION_ID}"

az group create \
  --name "${RESOURCE_GROUP}" \
  --location "${LOCATION}" \
  --output none

az acr create \
  --resource-group "${RESOURCE_GROUP}" \
  --name "${ACR_NAME}" \
  --sku Basic \
  --admin-enabled false \
  --output none

az aks create \
  --resource-group "${RESOURCE_GROUP}" \
  --name "${AKS_CLUSTER_NAME}" \
  --location "${LOCATION}" \
  --node-count 1 \
  --node-vm-size "${NODE_VM_SIZE}" \
  --enable-managed-identity \
  --enable-aad \
  --enable-azure-rbac \
  --enable-oidc-issuer \
  --enable-workload-identity \
  --attach-acr "${ACR_NAME}" \
  --generate-ssh-keys \
  --output none

az aks get-credentials \
  --resource-group "${RESOURCE_GROUP}" \
  --name "${AKS_CLUSTER_NAME}" \
  --admin \
  --overwrite-existing \
  --output none

# Bootstrap the namespace once with cluster-admin credentials.
# The GitHub deployment identity configured later remains namespace-scoped and non-admin.
kubectl apply -f k8s/namespace.yaml

echo
echo "Infrastructure created. Save these values:"
echo "AZURE_RESOURCE_GROUP=${RESOURCE_GROUP}"
echo "AKS_CLUSTER_NAME=${AKS_CLUSTER_NAME}"
echo "ACR_NAME=${ACR_NAME}"
echo "K8S_NAMESPACE=${K8S_NAMESPACE}"
