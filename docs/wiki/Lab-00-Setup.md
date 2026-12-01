# Lab 00 — Setup

Install Docker, kind, and kubectl, create your first Kubernetes cluster, install the ingress controller, and build the demo app image.

| Time | Level | You need first |
| --- | --- | --- |
| About 1 hour | Novice | Docker, 8 GB of RAM, 20 GB of free disk |

## Purpose

Nothing in this repo works without a cluster, so the first lab is the cluster. By the end of it you have a real Kubernetes control plane and two workers running as containers on your laptop, and you can prove it with `kubectl get nodes`.

## Concepts

- **kind is Kubernetes in Docker.** Each node is a Docker container running real upstream Kubernetes v1.37.0 — not a lookalike. kind is the tool the Kubernetes project itself uses to test Kubernetes.
- **The node image is pinned by digest.** The cluster config names `kindest/node:v1.37.0@sha256:a1ed56cf…`, so the cluster you build is the one these labs were written against.
- **The ingress controller listens on the node's ports.** The cluster config maps your laptop's ports 80 and 443 to the control-plane node, and the ingress-nginx controller binds them with hostPort. That is how `http://app.local/` reaches the cluster in Lab 04.
- **The app image lives only on your machine.** It is built from `app/` and loaded into the nodes with `kind load docker-image`. There is no registry, which is why the manifests use `imagePullPolicy: IfNotPresent`.

## Checkpoints

- `bash check-env.sh` — all 10 checks PASS.
- `kubectl get nodes` — 3 nodes, all Ready, v1.37.0.
- `kubectl get storageclass` — `standard (default)` exists.
- `kubectl -n ingress-nginx get pods` — controller Running.
- `docker images | grep crashloop-app` — `crashloop-app:1.0.0` exists on your laptop.

## Gotchas

- **The first cluster creation is slow.** The node image is about 1 GB. If it fails halfway, delete the cluster and try again — a half-created cluster is not worth debugging.
- **Docker Desktop on macOS/Windows is a VM.** Give it at least 8 GB of memory in Docker Desktop's settings. The default allocation is often 2 GB, and a kind cluster will not fit in it.
- **The ingress controller's LoadBalancer Service never gets an external IP on kind.** That is normal. The controller is reachable through the hostPort mapping, not through the Service.

Full steps: [labs/00-setup/README.md](https://github.com/NetworkNerd1337/CrashLoopBackOff/blob/main/labs/00-setup/README.md)

**Next:** [Lab 01 — First Deployment](Lab-01-First-Deployment)
