# CI/CD Pipeline Walkthrough

## 1. The delivery chain

```text
Developer commit
  -> GitHub repository
  -> CI: restore, compile, unit test
  -> CD on main: authenticate to Azure with OIDC
  -> build Docker image
  -> push image to Azure Container Registry (ACR)
  -> authenticate to AKS
  -> render Kubernetes Deployment with the Git commit SHA
  -> kubectl apply
  -> Kubernetes rolling update
  -> readiness probes approve new pods
  -> old pods are terminated
```

## 2. CI versus CD

**Continuous Integration (CI)** runs on pull requests and feature-branch pushes. It checks whether code integrates safely by restoring dependencies, compiling, and running tests.

**Continuous Delivery/Deployment (CD)** runs after code reaches `main`. It creates a deployable artifact and releases it. This sample automatically deploys to the GitHub `production` environment, so it demonstrates continuous deployment. Add a required reviewer to that environment to turn it into continuous delivery with a manual approval gate.

## 3. Artifact flow

The Docker image is the deployable artifact. The pipeline publishes two tags:

- `<git-sha>`: immutable deployment tag used by AKS.
- `latest`: human-friendly convenience tag; it is not used to identify the deployed release.

Using the SHA means the running code can be traced directly to the source commit.

## 4. Authentication flow

The workflow requests a short-lived GitHub OIDC token. Microsoft Entra ID trusts only the configured repository and GitHub environment. Azure then issues a short-lived access token.

No long-lived Azure client secret is stored in GitHub.

The deployer gets only:

- `AcrPush` on the specific ACR.
- `Azure Kubernetes Service Cluster User Role` on the specific cluster.
- `Azure Kubernetes Service RBAC Writer` only in the `aks-cicd-demo` namespace.

## 5. Container build

The Dockerfile uses two stages:

1. `sdk` image: restore and publish the application.
2. `aspnet` runtime image: copy only published output and run as the built-in non-root `app` user.

This produces a smaller runtime image and avoids shipping compilers and source code.

## 6. Kubernetes rollout

The Deployment asks Kubernetes to keep two replicas. During an update:

- `maxUnavailable: 0` keeps all existing replicas available.
- `maxSurge: 1` allows one extra new pod during rollout.
- The readiness probe prevents traffic from reaching an unready pod.
- The liveness probe allows Kubernetes to restart a stuck process.
- The rollout command fails the pipeline if the new release never becomes ready.

## 7. Configuration

The ConfigMap contains non-secret runtime configuration. Real credentials should be stored in Azure Key Vault and accessed through Microsoft Entra Workload ID or synchronized with the Secrets Store CSI Driver. Do not commit passwords or connection strings into Git, Dockerfiles, or plain Kubernetes manifests.

## 8. Rollback

List rollout history:

```bash
kubectl rollout history deployment/aks-cicd-demo -n aks-cicd-demo
```

Undo the most recent rollout:

```bash
kubectl rollout undo deployment/aks-cicd-demo -n aks-cicd-demo
```

For a deterministic rollback, deploy a known prior image SHA rather than relying only on `rollout undo`.
