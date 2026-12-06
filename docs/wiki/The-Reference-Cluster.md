# The Reference Cluster

The lab cluster: kind nodes, the demo app, networking, storage, and what "healthy" looks like.

| Time | Level | You need first |
| --- | --- | --- |
| 15 minutes to read | Novice | Nothing (this is the map, not the build |

## The pieces

Three node containers, one demo app, one ingress controller) all on your laptop:

| Piece | What it is | Version |
| --- | --- | --- |
| kind cluster `crashloop` | 1 control-plane node + 2 worker nodes, each a Docker container | kind v0.33.0, Kubernetes v1.37.0 |
| ingress-nginx | The ingress controller, from its kind-specific manifest | Controller v1.15.1 |
| crashloop-app | Small Flask service: `/`, `/health`, `/ready`, `/visits`, `/info`, `/eat` | 1.0.0 (built from `app/`) |
| metrics-server | Resource usage for `kubectl top` (installed in Lab 06) | v0.9.1 |

A note on ingress-nginx: the project was archived in 2026, so it won't get new releases. The version pinned here (v1.15.1) is fine for a throwaway local kind cluster, and nothing in these labs needs anything newer. Gateway API is where the ecosystem is heading, so if you build something real after this, look there first.

The cluster config is in `labs/00-setup/kind-config.yaml`. The node image is pinned by digest (`kindest/node:v1.37.0@sha256:a1ed56cf…`), so the cluster you build is the one these labs were written against.

```mermaid
flowchart TB
    classDef code fill:#1A1A1A,stroke:#4ADE80,stroke-width:2px,color:#E5E5E5
    classDef gate fill:#1A1A1A,stroke:#C9A86A,stroke-width:2px,color:#E5E5E5
    classDef live fill:#0F2A4A,stroke:#38BDF8,stroke-width:2px,color:#E5E5E5
    classDef you fill:#14532D,stroke:#22C55E,stroke-width:2px,color:#E5E5E5
    YOU[You: kubectl, on your laptop]:::you --> API[API server, control-plane node]:::live
    API --> CP[Control plane: etcd, scheduler, controller-manager]:::live
    API --> W1[Worker 1: app pods]:::code
    API --> W2[Worker 2: app pods]:::code
    NET[Ingress: hostPort 80/443 on the control-plane node]:::gate --> ING[ingress-nginx controller]:::live
    ING --> SVC[Service crashloop-app. ClusterIP]:::code
    SVC --> W1
    SVC --> W2
```

## How traffic flows

1. You curl `http://app.local/` on your laptop.
2. The request hits your laptop's port 80, which the cluster config maps to the control-plane node's port 80.
3. The ingress-nginx controller listens on the node's port 80 (hostPort), reads the Ingress rule for host `app.local`, and forwards to the Service.
4. The Service forwards to a pod whose labels match its selector, on port 5000.
5. The pod answers. If any link in that chain is wrong, the request fails, and each lab breaks a different link.

## How storage works

kind ships one StorageClass, `standard`, backed by the local-path provisioner (`rancher.io/local-path`). A PVC asks for storage; the provisioner creates a directory on the node as the volume. It supports ReadWriteOnce only, and it deletes the volume when the claim is deleted (reclaim policy `Delete`). Those three facts explain every fault in Lab 05.

## What "healthy" looks like

- `kubectl get nodes`: three nodes, all `Ready`, version v1.37.0.
- `kubectl get storageclass`: `standard (default)`, provisioner `rancher.io/local-path`.
- `kubectl -n ingress-nginx get pods`: the controller Running, 1/1 Ready.
- `kubectl -n demo get pods`: two pods, `1/1 Running`, `0` restarts.
- `curl http://localhost:8080/health` (via port-forward), `{"status": "ok"}`.
- `curl http://app.local/`: the app JSON.

## Limits

- **The cluster wants 8 GB of RAM.** Three node containers plus the ingress controller and the demo app use roughly 4 GB while running. On an 8 GB laptop it runs, but only just; close other heavy programs first. On 16 GB it is comfortable. kind publishes no official minimum; the 8 GB floor is the lab's own guidance, derived from what the cluster actually runs.
- **No cluster can be created without a Docker daemon.** kind needs Docker. CI checks the manifests with kubeconform and runs the app's tests with pytest. A full Lab 00 run on a fresh machine is still the real test, so if a step doesn't match what the lab says, open an issue.
- **The ingress controller's LoadBalancer Service never gets an external IP on kind.** That is normal. The controller is reachable through the hostPort mapping, not through that Service.

The full build instructions are in [Lab 00: Setup](Lab-00-Setup).

**Next:** [Lab 00: Setup](Lab-00-Setup)
