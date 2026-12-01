# Lab 00 — Setup

Install Docker, kind, and kubectl, create your first Kubernetes
cluster, install the ingress controller, and build the demo app
image.

> **Purpose:** nothing in this repo works without a cluster, so the
> first lab is the cluster. By the end of it you have a real
> Kubernetes control plane and two workers running as containers on
> your laptop, and you can prove it with `kubectl get nodes`.

| Time | Level | You need first |
| --- | --- | --- |
| About 1 hour | Novice | Docker, 8 GB of RAM, 20 GB of free disk |

## What you are building

One kind cluster called `crashloop`, plus two things that live
on top of it:

- **The cluster itself** — one control-plane node and two worker
  nodes, each a Docker container running Kubernetes v1.37.0. kind
  (Kubernetes in Docker) is the tool the Kubernetes project itself
  uses to test Kubernetes: it runs conformance-grade, upstream
  Kubernetes, not a lookalike. The cluster config is in
  `kind-config.yaml`; the node image is pinned by digest, so the
  cluster you build is the one these labs were written against.
- **The ingress controller** — ingress-nginx, installed from its
  kind-specific manifest. It is what makes Lab 04's Ingress work:
  it watches Ingress objects and routes outside traffic to your
  Services. It listens on the control-plane node's ports 80 and
  443 (via hostPort), which the cluster config maps to your
  laptop's ports 80 and 443.
- **The demo app image** — `crashloop-app:1.0.0`, built from
  `app/` and loaded into the kind nodes with `kind load
  docker-image`. There is no registry involved: the image lives
  only on your machine, which is why the manifests use
  `imagePullPolicy: IfNotPresent`.

```text
                    +------------------+
                    |  your laptop     |
                    |  :80 / :443      |
                    +--------^---------+
                             | hostPort
              +--------------+--------------+
              |  kind cluster "crashloop"   |
              |                             |
              |  control-plane node         |
              |   + ingress-nginx           |
              |   + api-server, etcd, ...   |
              |                             |
              |  worker node 1   worker 2   |
              |   + crashloop-app pods      |
              +-----------------------------+
```

## Steps

### 1. Install Docker

kind runs its nodes as Docker containers, so Docker is the one
hard requirement. On Linux, install Docker Engine (24 or newer).
On macOS or Windows, install Docker Desktop and start it — kind
talks to the same Docker daemon either way.

Prove it works:

```bash
docker run hello-world
```

If that prints "Hello from Docker!", Docker is ready. If it
errors, fix Docker before going on — nothing else in this repo
can work without it.

### 2. Install kind v0.33.0

kind is a single binary. Download the pinned release (Linux x86_64
shown; swap `amd64` for `arm64` on Apple Silicon or ARM Linux, and
use the `darwin` binaries on macOS):

```bash
curl -Lo ./kind https://kind.sigs.k8s.io/dl/v0.33.0/kind-linux-amd64
chmod +x ./kind
sudo mv ./kind /usr/local/bin/kind
```

Or with Go, if you have it: `go install sigs.k8s.io/kind@v0.33.0`.

Check it:

```bash
kind version
```

Expect `kind v0.33.0` (plus a Go version). If you already have a
newer kind, that is fine — but do not use an older one: the
cluster config in this repo uses the v1alpha4 format and the
v1.37.0 node image, which older kind releases do not ship.

### 3. Install kubectl v1.37.3

kubectl is the command-line client. It must be within one minor
version of the cluster's API server — the cluster is v1.37, so
kubectl v1.36, v1.37, or v1.38 works. Install the pinned version
and verify its checksum (Linux x86_64 shown):

```bash
curl -LO "https://dl.k8s.io/release/v1.37.3/bin/linux/amd64/kubectl"
curl -LO "https://dl.k8s.io/release/v1.37.3/bin/linux/amd64/kubectl.sha256"
echo "$(cat kubectl.sha256)  kubectl" | sha256sum --check
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
```

Check it:

```bash
kubectl version --client
```

Expect `Client Version: v1.37.3`. (The `.sha256` file from dl.k8s.io
contains only the bare hash, no filename — that is why the
`echo` line adds the filename back before `sha256sum --check`.)

On macOS, `brew install kubectl` works too, but it installs
whatever is current — check the version afterwards and make sure
it is within one minor of 1.37.

### 4. Check the machine

Run the check script from this directory. It has ten checks and
tells you what is missing:

```bash
bash check-env.sh
```

All ten must pass before you go on. The two that catch people most:

- **RAM.** The cluster is three node containers plus the ingress
  controller and the demo app. 8 GB is the recommended floor; on
  an 8 GB laptop, close other heavy programs first. On 16 GB you
  are comfortable.
- **Ports 80 and 443.** The cluster config maps them to the
  control-plane node for the ingress controller. If something on
  your laptop already listens on port 80 (a local web server, for
  example), change the `hostPort` values in `kind-config.yaml`
  before creating the cluster, and use those ports in Lab 04.

### 5. Create the cluster

From this directory:

```bash
kind create cluster --name crashloop --config kind-config.yaml
```

First creation takes a few minutes while Docker pulls the node
image (about 1 GB). Watch it:

```bash
kubectl get nodes
```

Expect output like this (example):

```text
NAME                        STATUS   ROLES           AGE   VERSION
crashloop-control-plane   Ready    control-plane   2m    v1.37.0
crashloop-worker          Ready    <none>          2m    v1.37.0
crashloop-worker2         Ready    <none>          2m    v1.37.0
```

All three nodes must say `Ready`. If a node says `NotReady`,
wait a minute and look again — the first boot is the slow one.

kind wrote a kubeconfig entry for the cluster (`kubectl config
get-contexts` shows `kind-crashloop`). That file is how kubectl
talks to the cluster; kind manages it, and you do not need to edit
it.

### 6. Check the storage that kind ships

kind comes with a default StorageClass, so Lab 05 works without
installing anything:

```bash
kubectl get storageclass
```

Expect output like this (example):

```text
NAME                 PROVISIONER             RECLAIMPOLICY   VOLUMEBINDINGMODE      AGE
standard (default)   rancher.io/local-path   Delete          WaitForFirstConsumer   1m
```

The provisioner is `rancher.io/local-path`: it creates a volume
as a directory on the node. That is all Lab 05 needs, and it is
also why Lab 05's faults behave the way they do.

### 7. Install the ingress controller

```bash
kubectl apply -f https://raw.githubusercontent.com/kubernetes/ingress-nginx/main/deploy/static/provider/kind/deploy.yaml
```

This installs ingress-nginx controller v1.15.1 (the version in
that manifest at the time of writing). Wait for it to be ready:

```bash
kubectl wait --namespace ingress-nginx \
  --for=condition=ready pod \
  --selector=app.kubernetes.io/component=controller \
  --timeout=120s
```

Then check it:

```bash
kubectl -n ingress-nginx get pods
```

The controller pod should be Running, 1/1 Ready. Its Service is
type LoadBalancer with no external IP — that is expected on kind
without a cloud provider. The controller is still reachable: the
manifest sets hostPort 80 and 443 on the controller container, so
traffic to your laptop's port 80 reaches it through the
control-plane node.

### 8. Build the demo app image and load it into the cluster

From the repository root:

```bash
docker build -t crashloop-app:1.0.0 app/
kind load docker-image crashloop-app:1.0.0 --name crashloop
```

`kind load` copies the image into every node container. Check it
arrived:

```bash
docker exec crashloop-worker crictl images | grep crashloop-app
```

(If `crictl` is not on your path inside the node, use `docker exec
crashloop-worker ctr -n k8s.io images ls | grep crashloop-app`
instead.)

## Expected output

- `kubectl get nodes` shows three nodes, all `Ready`, version
  v1.37.0.
- `kubectl get storageclass` shows `standard (default)` with
  provisioner `rancher.io/local-path`.
- `kubectl -n ingress-nginx get pods` shows the controller
  Running, 1/1 Ready.
- `docker build` succeeds and `kind load` reports the image
  loaded on all three nodes.

## Check your work

- [ ] `bash check-env.sh` — all 10 checks PASS.
- [ ] `kubectl get nodes` — 3 nodes, all Ready, v1.37.0.
- [ ] `kubectl get storageclass` — `standard (default)` exists.
- [ ] `kubectl -n ingress-nginx get pods` — controller Running.
- [ ] `docker images | grep crashloop-app` — `crashloop-app:1.0.0`
      exists on your laptop.
- [ ] `kubectl cluster-info` — prints the control-plane address
      without errors.

## Gotchas

- **The first cluster creation is slow.** The node image is about
  1 GB. If it fails halfway, run `kind delete cluster --name
  crashloop` and try again — a half-created cluster is not worth
  debugging.
- **Docker Desktop on macOS/Windows is a VM.** Give it at least
  8 GB of memory in Docker Desktop's settings (Settings →
  Resources). The default allocation is often 2 GB, and a kind
  cluster will not fit in it.
- **Ports 80 and 443 are privileged on Linux.** kind maps them
  through Docker, so no extra privilege is needed — but if another
  process already holds one of them, the cluster still creates
  and the mapping silently fails. Check with `ss -tlnp | grep -E
  ':80 |:443 '` before creating the cluster.
- **The ingress controller's LoadBalancer Service never gets an
  external IP on kind.** That is normal. The controller is
  reachable through the hostPort mapping, not through the Service.
  Do not install MetalLB or a cloud provider to "fix" it.
- **Do not edit the kubeconfig by hand.** kind manages the
  `kind-crashloop` context. If kubectl stops talking to the
  cluster, `kind export kubeconfig --name crashloop` rewrites it.

## Stopping and starting

Stop the cluster when you are done for the day — three node
containers use a few GB of RAM while they run:

```bash
kind delete cluster --name crashloop   # or: bash delete-cluster.sh
```

Deleting the cluster deletes everything in it, including the
app and its data. That is the point of a lab cluster: it is cheap
to recreate. Run Lab 00 steps 5–8 again and you are back where
you started. (The node image stays in Docker's cache, so the
second creation is fast.)
