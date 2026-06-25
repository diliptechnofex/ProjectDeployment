# ASP.NET Core 8 CI/CD -> Docker -> ACR -> AKS

This repository is a runnable learning project showing the complete delivery path for an ASP.NET Core 8 Web API:

```text
Code -> GitHub -> CI -> Docker build -> Azure Container Registry -> AKS -> Kubernetes rolling deployment
```

The project uses **GitHub Actions**, **Docker**, **Azure Container Registry (ACR)**, **Azure Kubernetes Service (AKS)**, **Microsoft Entra ID**, **OIDC federation**, and Kubernetes manifests.

> This sample uses .NET 8 because the requested target was .NET 8 or 9. As of June 2026, both .NET 8 and .NET 9 are in maintenance and reach end of support on November 10, 2026. For a brand-new long-lived production system, use the current supported LTS version; the CI/CD, Docker, and AKS design remains the same.

## What is included

```text
.
├── .github/workflows/
│   ├── ci.yml                     # Pull-request and branch validation
│   └── cd.yml                     # Build image, push to ACR, deploy to AKS
├── src/AksCicdDemo.Api/
│   ├── Controllers/
│   ├── Models/
│   ├── Services/
│   ├── Dockerfile
│   └── Program.cs
├── tests/AksCicdDemo.Api.Tests/   # xUnit unit tests
├── k8s/
│   ├── namespace.yaml
│   ├── configmap.yaml
│   ├── deployment.yaml
│   ├── service.yaml
│   ├── hpa.yaml
│   └── pdb.yaml
├── scripts/
│   ├── local/
│   └── azure/
└── docs/
    ├── TERMS.md
    ├── PIPELINE_WALKTHROUGH.md
    └── TROUBLESHOOTING.md
```

## Architecture

```text
Developer
   |
   | git push / pull request
   v
GitHub Repository
   |
   +--> CI workflow
   |      restore -> build -> test
   |
   +--> CD workflow on main
          |
          +--> GitHub OIDC -> Microsoft Entra ID
          +--> Docker Buildx builds image
          +--> Image pushed to ACR with Git SHA tag
          +--> kubelogin + AKS context
          +--> Kubernetes manifests applied
          +--> Deployment performs rolling update
                         |
                         v
               Azure Load Balancer
                         |
                         v
                Service -> API Pods
```

## Prerequisites

Local development:

- .NET 8 SDK
- Git
- Docker Desktop or Docker Engine

Azure deployment:

- Azure subscription
- Azure CLI
- `kubectl`
- `kubelogin`
- GitHub repository
- Permission to create resource groups, ACR, AKS, app registrations, federated credentials, and role assignments

Azure Cloud Shell already includes many of these command-line tools and is the easiest place to run the Azure scripts.

## 1. Run the API locally

```bash
dotnet restore AksCicdDemo.sln
dotnet build AksCicdDemo.sln --configuration Release --no-restore
dotnet test AksCicdDemo.sln --configuration Release --no-build
dotnet run --project src/AksCicdDemo.Api/AksCicdDemo.Api.csproj
```

Open:

```text
http://localhost:5080/
http://localhost:5080/api/products
http://localhost:5080/api/info
http://localhost:5080/health/live
http://localhost:5080/health/ready
```

Example API calls:

```bash
curl http://localhost:5080/api/products

curl -X POST http://localhost:5080/api/products \
  -H "Content-Type: application/json" \
  -d '{"name":"Laptop Stand","price":49.95}'
```

## 2. Build and run the Docker image locally

From the repository root:

```bash
docker build \
  --file src/AksCicdDemo.Api/Dockerfile \
  --tag aks-cicd-demo:local \
  .

docker run --rm \
  --name aks-cicd-demo \
  --publish 8080:8080 \
  --env APP_MESSAGE="Hello from Docker" \
  aks-cicd-demo:local
```

Test it:

```bash
curl http://localhost:8080/
curl http://localhost:8080/api/products
curl http://localhost:8080/health/ready
```

The Dockerfile uses a multi-stage build. Compilation happens in the SDK image, while the final container contains only the ASP.NET Core runtime and published files. The final process runs as the built-in non-root `app` user.

## 3. Create the Azure infrastructure

Clone the repository into Azure Cloud Shell or upload it, then set your subscription:

```bash
export AZURE_SUBSCRIPTION_ID="your-subscription-id"
export LOCATION="australiaeast"
```

Run:

```bash
chmod +x scripts/azure/*.sh scripts/local/*.sh
./scripts/azure/01-create-infrastructure.sh
```

The script creates:

- Resource group
- Basic-tier Azure Container Registry
- AKS cluster with Microsoft Entra integration and Azure RBAC
- ACR-to-AKS pull permission
- OIDC issuer and Workload Identity support
- `aks-cicd-demo` Kubernetes namespace

The bootstrap script uses AKS admin credentials only to create the namespace. The GitHub deployment identity created later receives non-admin write access only inside that namespace. After assigning permanent platform-admin access, a hardened production cluster should disable local accounts.

The script prints the generated ACR name. Save all printed values.

### Cost warning

AKS worker nodes, public IP/load balancer resources, container registry, logging, and network traffic can incur charges. Run the destroy script after learning:

```bash
export AZURE_RESOURCE_GROUP="rg-aks-cicd-demo"
./scripts/azure/03-destroy.sh
```

## 4. Push the project to GitHub

```bash
git init
git add .
git commit -m "Initial ASP.NET Core AKS CI/CD demo"
git branch -M main
git remote add origin <your-github-repository>
git push -u origin main
```

The first push may trigger CD before OIDC and variables are configured. That run can fail safely; configure the next step and rerun it.

## 5. Configure passwordless GitHub-to-Azure authentication

Set the values printed by the infrastructure script:

```bash
export GITHUB_OWNER="your-github-user-or-organization"
export GITHUB_REPOSITORY="your-repository-name"
export AZURE_RESOURCE_GROUP="rg-aks-cicd-demo"
export AKS_CLUSTER_NAME="aks-cicd-demo"
export ACR_NAME="the-generated-acr-name"
```

Run:

```bash
./scripts/azure/02-configure-github-oidc.sh
```

This script creates:

1. A Microsoft Entra application and service principal.
2. A federated credential trusting only:

```text
repo:OWNER/REPOSITORY:environment:production
```

3. Least-privilege Azure roles:

- `AcrPush` on the registry.
- `Azure Kubernetes Service Cluster User Role` on the cluster.
- `Azure Kubernetes Service RBAC Writer` only in the application namespace.

## 6. Configure the GitHub production environment

In the repository:

```text
Settings -> Environments -> New environment -> production
```

Add environment secrets:

```text
AZURE_CLIENT_ID
AZURE_TENANT_ID
AZURE_SUBSCRIPTION_ID
```

Add environment variables:

```text
AZURE_RESOURCE_GROUP
AKS_CLUSTER_NAME
ACR_NAME
```

The OIDC script prints the exact values and optional GitHub CLI commands.

For a controlled production process, add required reviewers to the `production` environment. The pipeline will finish validation, then pause before the protected image-build and deployment job.

## 7. Trigger the complete pipeline

Commit a small change and push it to `main`:

```bash
git add .
git commit -m "Trigger AKS deployment"
git push
```

The CD workflow performs:

1. Restore NuGet dependencies.
2. Compile in Release mode.
3. Run tests.
4. Request a short-lived OIDC token.
5. Sign in to Azure without a client secret.
6. Sign Docker in to ACR.
7. Build and push the image.
8. Tag the image with the exact Git commit SHA.
9. Authenticate to AKS through Microsoft Entra ID and `kubelogin`.
10. Replace manifest placeholders with the immutable image reference and release SHA.
11. Apply ConfigMap, Service, PDB, HPA, and Deployment.
12. Wait for rollout success.

## 8. Verify the deployment

```bash
az aks get-credentials \
  --resource-group rg-aks-cicd-demo \
  --name aks-cicd-demo \
  --overwrite-existing

kubelogin convert-kubeconfig -l azurecli

kubectl get deployment,pods,service,hpa,pdb -n aks-cicd-demo
```

Get the public IP:

```bash
kubectl get service aks-cicd-demo \
  -n aks-cicd-demo \
  -o jsonpath='{.status.loadBalancer.ingress[0].ip}'
```

Then open:

```text
http://<external-ip>/
http://<external-ip>/api/products
http://<external-ip>/api/info
```

The `/api/info` response shows the deployed Git SHA and pod machine name. Refresh it several times to see requests reaching different replicas.

## 9. Understand the Kubernetes files

### Namespace

Creates an isolation and RBAC boundary. The deployment identity can write only inside this namespace.

### ConfigMap

Stores non-sensitive environment configuration. Never place production passwords in this file.

### Deployment

Defines:

- Two replicas
- Rolling update strategy
- Non-root and read-only container security
- CPU and memory requests/limits
- Readiness and liveness probes
- Immutable image injected by the pipeline

### Service

Creates a stable service address and an Azure public load balancer. A real production platform normally adds an ingress controller, domain, TLS certificate, web application firewall, and private networking as required.

### HPA

Scales replicas between 2 and 5 based on CPU utilization. Pod scaling does not automatically guarantee node capacity; production clusters normally use the cluster autoscaler or AKS Automatic as well.

### PDB

Keeps at least one replica available during voluntary disruptions such as node maintenance.

## 10. CI/CD terms in this project

- **CI:** `ci.yml` and the validation job in `cd.yml` restore, build, and test code.
- **CD:** `cd.yml` publishes and deploys the accepted release.
- **Pipeline:** Automated workflow from commit to running pods.
- **Runner:** GitHub-hosted Ubuntu machine executing jobs.
- **Artifact:** Docker image stored in ACR.
- **Immutable tag:** Git SHA tag that never changes meaning.
- **Registry:** ACR stores and distributes images.
- **Orchestrator:** Kubernetes schedules, heals, scales, and updates containers.
- **Cluster:** AKS-managed Kubernetes environment.
- **Node:** Azure VM that runs pods.
- **Pod:** One running API container instance in this example.
- **Deployment:** Controller that maintains replicas and releases updates.
- **Service:** Stable networking in front of changing pods.
- **OIDC:** Passwordless identity federation using short-lived tokens.
- **RBAC:** Permission assignment to the GitHub deployer.

See `docs/TERMS.md` for a fuller glossary and `docs/PIPELINE_WALKTHROUGH.md` for the detailed execution flow.

## 11. Recommended production improvements

After understanding this baseline, add these in order:

1. Ingress controller, DNS, and HTTPS/TLS.
2. Azure Key Vault with Microsoft Entra Workload ID.
3. Azure Monitor, managed Prometheus, dashboards, and alerts.
4. Separate development, UAT, and production namespaces or clusters.
5. GitHub environment approvals and branch protection rules.
6. Container vulnerability scanning and dependency scanning.
7. Database migrations as a controlled one-off job rather than API startup work.
8. Private ACR/AKS networking where required.
9. Infrastructure as Code using Bicep or Terraform.
10. GitOps using Flux for larger platforms.
11. Image signing, policy enforcement, and software supply-chain attestations.
12. Canary or blue/green deployment for high-risk releases.

## Important design decisions

### Why the pipeline builds once and deploys by SHA

The Git SHA provides traceability and prevents `latest` from silently changing the code behind a deployment. Promotion between environments should reuse the same image digest rather than rebuild source separately for every environment.

### Why OIDC instead of an Azure client secret

OIDC creates short-lived Azure access without storing a long-lived Azure password in GitHub. The trust rule is constrained to the repository and `production` environment.

### Why the namespace is created outside CD

The GitHub identity has namespace-scoped writer permission and therefore cannot create cluster-wide namespaces. The platform bootstrap creates the namespace once; the application pipeline manages only application resources inside it.

### Why the example uses in-memory data

It keeps the deployment example runnable without database cost or migrations. Data is intentionally not persistent and differs between replicas. A real API should use an external managed database, not pod-local memory or filesystem storage.
