# Troubleshooting

## Pipeline cannot sign in to Azure

Check that:

1. The workflow job has `permissions: id-token: write`.
2. The job uses the `production` GitHub environment.
3. The federated credential subject exactly matches `repo:OWNER/REPOSITORY:environment:production`.
4. `AZURE_CLIENT_ID`, `AZURE_TENANT_ID`, and `AZURE_SUBSCRIPTION_ID` are configured in that environment.

## ACR push is denied

Confirm the GitHub service principal has `AcrPush` on the exact registry resource:

```bash
az role assignment list --assignee <client-id> --scope <acr-resource-id> -o table
```

Role assignment propagation can take several minutes after creation.

## AKS context fails

Confirm both permissions exist:

- `Azure Kubernetes Service Cluster User Role` on the cluster.
- `Azure Kubernetes Service RBAC Writer` on the application namespace.

Also confirm `kubelogin` is installed before `aks-set-context` and `use-kubelogin` is enabled.

## ImagePullBackOff

Inspect the pod:

```bash
kubectl describe pod <pod-name> -n aks-cicd-demo
```

Confirm AKS is attached to ACR:

```bash
az aks check-acr \
  --resource-group <resource-group> \
  --name <aks-name> \
  --acr <acr-name>.azurecr.io
```

## Pod never becomes ready

```bash
kubectl get pods -n aks-cicd-demo
kubectl describe pod <pod-name> -n aks-cicd-demo
kubectl logs <pod-name> -n aks-cicd-demo
kubectl get events -n aks-cicd-demo --sort-by=.metadata.creationTimestamp
```

Test the health endpoint from inside the cluster or use port forwarding:

```bash
kubectl port-forward service/aks-cicd-demo 8080:80 -n aks-cicd-demo
curl http://localhost:8080/health/ready
```

## External IP remains pending

The Azure load balancer may still be provisioning. Watch it:

```bash
kubectl get service aks-cicd-demo -n aks-cicd-demo --watch
```

Also check Azure quota, policy, permissions, and cluster networking.

## HPA shows unknown CPU

Wait for metrics to become available and confirm CPU requests are defined. Then run:

```bash
kubectl top pods -n aks-cicd-demo
kubectl describe hpa aks-cicd-demo -n aks-cicd-demo
```

## Local container cannot write files

The Kubernetes container filesystem is read-only by design. Store temporary data in a mounted writable volume and persistent data in an external database or managed storage service.
