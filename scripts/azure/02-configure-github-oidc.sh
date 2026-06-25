#!/usr/bin/env bash
set -euo pipefail

# Creates a Microsoft Entra application/service principal trusted by one GitHub Environment.
# Example:
#   export GITHUB_OWNER="your-user-or-org"
#   export GITHUB_REPOSITORY="aks-cicd-demo"
#   export AZURE_RESOURCE_GROUP="rg-aks-cicd-demo"
#   export AKS_CLUSTER_NAME="aks-cicd-demo"
#   export ACR_NAME="akscicddemo123456"
#   ./scripts/azure/02-configure-github-oidc.sh

: "${GITHUB_OWNER:?Set GITHUB_OWNER}"
: "${GITHUB_REPOSITORY:?Set GITHUB_REPOSITORY}"
: "${AZURE_RESOURCE_GROUP:?Set AZURE_RESOURCE_GROUP}"
: "${AKS_CLUSTER_NAME:?Set AKS_CLUSTER_NAME}"
: "${ACR_NAME:?Set ACR_NAME}"

GITHUB_ENVIRONMENT="${GITHUB_ENVIRONMENT:-production}"
K8S_NAMESPACE="${K8S_NAMESPACE:-aks-cicd-demo}"
APP_DISPLAY_NAME="${APP_DISPLAY_NAME:-github-${GITHUB_REPOSITORY}-aks-deployer}"

SUBSCRIPTION_ID="$(az account show --query id --output tsv)"
TENANT_ID="$(az account show --query tenantId --output tsv)"

APP_OBJECT_ID="$(az ad app create \
  --display-name "${APP_DISPLAY_NAME}" \
  --query id \
  --output tsv)"

CLIENT_ID="$(az ad app show \
  --id "${APP_OBJECT_ID}" \
  --query appId \
  --output tsv)"

SP_OBJECT_ID="$(az ad sp create \
  --id "${CLIENT_ID}" \
  --query id \
  --output tsv)"

cat > federated-credential.json <<EOF
{
  "name": "github-${GITHUB_ENVIRONMENT}",
  "issuer": "https://token.actions.githubusercontent.com",
  "subject": "repo:${GITHUB_OWNER}/${GITHUB_REPOSITORY}:environment:${GITHUB_ENVIRONMENT}",
  "description": "GitHub Actions ${GITHUB_ENVIRONMENT} deployment",
  "audiences": ["api://AzureADTokenExchange"]
}
EOF

az ad app federated-credential create \
  --id "${APP_OBJECT_ID}" \
  --parameters federated-credential.json \
  --output none
rm federated-credential.json

ACR_ID="$(az acr show \
  --resource-group "${AZURE_RESOURCE_GROUP}" \
  --name "${ACR_NAME}" \
  --query id \
  --output tsv)"

AKS_ID="$(az aks show \
  --resource-group "${AZURE_RESOURCE_GROUP}" \
  --name "${AKS_CLUSTER_NAME}" \
  --query id \
  --output tsv)"

# Push images to this registry only.
az role assignment create \
  --assignee-object-id "${SP_OBJECT_ID}" \
  --assignee-principal-type ServicePrincipal \
  --role AcrPush \
  --scope "${ACR_ID}" \
  --output none

# Download non-admin AKS credentials.
az role assignment create \
  --assignee-object-id "${SP_OBJECT_ID}" \
  --assignee-principal-type ServicePrincipal \
  --role "Azure Kubernetes Service Cluster User Role" \
  --scope "${AKS_ID}" \
  --output none

# Write Kubernetes resources only inside the application's namespace.
az role assignment create \
  --assignee-object-id "${SP_OBJECT_ID}" \
  --assignee-principal-type ServicePrincipal \
  --role "Azure Kubernetes Service RBAC Writer" \
  --scope "${AKS_ID}/namespaces/${K8S_NAMESPACE}" \
  --output none

echo
echo "Configure the GitHub environment '${GITHUB_ENVIRONMENT}' with these values:"
echo "Secrets:"
echo "  AZURE_CLIENT_ID=${CLIENT_ID}"
echo "  AZURE_TENANT_ID=${TENANT_ID}"
echo "  AZURE_SUBSCRIPTION_ID=${SUBSCRIPTION_ID}"
echo "Variables:"
echo "  AZURE_RESOURCE_GROUP=${AZURE_RESOURCE_GROUP}"
echo "  AKS_CLUSTER_NAME=${AKS_CLUSTER_NAME}"
echo "  ACR_NAME=${ACR_NAME}"

echo
if command -v gh >/dev/null 2>&1; then
  echo "GitHub CLI detected. To configure automatically, run:"
  echo "  gh api --method PUT repos/${GITHUB_OWNER}/${GITHUB_REPOSITORY}/environments/${GITHUB_ENVIRONMENT}"
  echo "  printf '%s' '${CLIENT_ID}' | gh secret set AZURE_CLIENT_ID --repo ${GITHUB_OWNER}/${GITHUB_REPOSITORY} --env ${GITHUB_ENVIRONMENT}"
  echo "  printf '%s' '${TENANT_ID}' | gh secret set AZURE_TENANT_ID --repo ${GITHUB_OWNER}/${GITHUB_REPOSITORY} --env ${GITHUB_ENVIRONMENT}"
  echo "  printf '%s' '${SUBSCRIPTION_ID}' | gh secret set AZURE_SUBSCRIPTION_ID --repo ${GITHUB_OWNER}/${GITHUB_REPOSITORY} --env ${GITHUB_ENVIRONMENT}"
  echo "  gh variable set AZURE_RESOURCE_GROUP --body '${AZURE_RESOURCE_GROUP}' --repo ${GITHUB_OWNER}/${GITHUB_REPOSITORY} --env ${GITHUB_ENVIRONMENT}"
  echo "  gh variable set AKS_CLUSTER_NAME --body '${AKS_CLUSTER_NAME}' --repo ${GITHUB_OWNER}/${GITHUB_REPOSITORY} --env ${GITHUB_ENVIRONMENT}"
  echo "  gh variable set ACR_NAME --body '${ACR_NAME}' --repo ${GITHUB_OWNER}/${GITHUB_REPOSITORY} --env ${GITHUB_ENVIRONMENT}"
fi
