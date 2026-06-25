# Core CI/CD, Docker, Azure, and Kubernetes Terms

## Source and pipeline terms

- **Repository:** Version-controlled source code and configuration.
- **Commit SHA:** Unique identifier for a Git commit. This project uses it as the immutable image tag.
- **Branch:** Independent line of development, such as `feature/x` or `main`.
- **Pull request:** Review and integration proposal before merging changes.
- **Workflow:** GitHub Actions YAML file that defines automated jobs.
- **Runner:** Machine that executes workflow jobs.
- **Job:** Group of steps running on one runner.
- **Step:** One action or command inside a job.
- **Trigger:** Event that starts a workflow, such as `push` or `pull_request`.
- **Artifact:** Versioned output produced by a build. Here, the Docker image is the release artifact.
- **Environment:** GitHub deployment boundary that can contain approvals, secrets, and variables.
- **Secret:** Sensitive pipeline value. This sample avoids an Azure client secret and uses OIDC.
- **Variable:** Non-sensitive configuration such as resource names.
- **OIDC federation:** Trust relationship that exchanges a GitHub identity token for a short-lived Azure token.
- **RBAC:** Role-Based Access Control; permissions assigned to an identity at a defined scope.

## Docker terms

- **Dockerfile:** Instructions for building a container image.
- **Image:** Immutable filesystem and metadata used to start containers.
- **Container:** Running instance of an image.
- **Layer:** Cached filesystem change created by a Dockerfile instruction.
- **Build context:** Files Docker may access during a build.
- **Multi-stage build:** Build pattern using a large SDK stage and a smaller runtime stage.
- **Registry:** Remote image store. This sample uses Azure Container Registry.
- **Repository (registry):** Named collection of image versions inside a registry.
- **Tag:** Human-readable image reference, such as a Git SHA or `latest`.
- **Digest:** Content-addressed immutable image identifier.

## Azure terms

- **Subscription:** Azure billing and governance boundary.
- **Resource group:** Lifecycle and access boundary containing related Azure resources.
- **ACR:** Azure Container Registry; stores private OCI/Docker images.
- **AKS:** Azure Kubernetes Service; managed Kubernetes control plane and worker nodes.
- **Microsoft Entra ID:** Azure identity system used for users, applications, and workload authentication.
- **Service principal:** Application identity in a tenant.
- **Federated credential:** Trust rule allowing GitHub OIDC tokens with a specific subject.
- **Managed identity:** Azure-managed identity for an Azure resource or workload.
- **Workload Identity:** OIDC-based identity for Kubernetes pods accessing Azure services.

## Kubernetes terms

- **Cluster:** Kubernetes control plane plus worker nodes.
- **Node:** Virtual machine that runs pods.
- **Namespace:** Logical isolation and permission boundary within a cluster.
- **Pod:** Smallest deployable Kubernetes unit; usually one application container.
- **Deployment:** Desired state for replicated stateless pods and rollout strategy.
- **Replica:** One pod copy managed by a Deployment.
- **ReplicaSet:** Controller used by a Deployment to maintain a specific pod version.
- **Service:** Stable virtual address routing traffic to matching pods.
- **LoadBalancer Service:** Requests a cloud load balancer and public IP.
- **Ingress:** HTTP routing layer normally used for domains, TLS, and path routing.
- **ConfigMap:** Non-secret configuration injected into pods.
- **Secret:** Kubernetes object for sensitive values; use an external secret system for stronger production security.
- **Readiness probe:** Determines when a pod may receive traffic.
- **Liveness probe:** Detects when a container should be restarted.
- **Resource request:** CPU/memory used by the scheduler when placing a pod.
- **Resource limit:** Maximum CPU/memory available to a container.
- **HPA:** Horizontal Pod Autoscaler; changes replica count using metrics.
- **PDB:** Pod Disruption Budget; limits voluntary simultaneous pod disruption.
- **Rolling update:** Gradual replacement of old pods with new pods.
- **Kubeconfig:** Client configuration used by `kubectl` to connect to a cluster.
- **kubectl:** Kubernetes command-line client.
- **kubelogin:** Microsoft Entra credential plugin used to authenticate `kubectl` to AKS.
