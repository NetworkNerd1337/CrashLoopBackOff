# Verification

How this repo was checked, what was verified against live sources,
and what could not be verified here. Nothing in this file is
presented as observed when it was not.

## Versions — verified live on 2026-12-01

| Tool | Version used | How verified |
| --- | --- | --- |
| kind | v0.33.0 (released 2026-08-26) | GitHub API, kubernetes-sigs/kind releases; default node image Kubernetes v1.37.0 |
| Kubernetes (node image) | v1.37.0, digest `sha256:a1ed56cfb0e7b93589bdf97c8cd566405a265939e3620fc4f5de89adff580ae5` | kind v0.33.0 release notes |
| kind cluster config | `kind.x-k8s.io/v1alpha4` | kind v0.33.0 release notes and docs |
| kubectl | v1.37.3 | `dl.k8s.io/release/stable.txt` on 2026-12-01; binary downloaded and SHA-256 verified |
| ingress-nginx controller | v1.15.1 (released 2026-03-19) | GitHub API, kubernetes/ingress-nginx releases; the kind provider manifest at `deploy/static/provider/kind/deploy.yaml` returns HTTP 200 and pins controller image `registry.k8s.io/ingress-nginx/controller:v1.15.1` |
| metrics-server | v0.9.1 (released 2026-10-29) | GitHub API, kubernetes-sigs/metrics-server releases; `components.yaml` download URL resolves |
| Flask | 3.1.3 | PyPI |
| gunicorn | 27.0.1 | PyPI |
| pytest | 9.2.0 | PyPI |
| PyYAML | 6.0.4 | PyPI |
| kubeconform | v0.8.0 (released 2026-06-04) | GitHub API, yannh/kubeconform releases; binary downloaded and run locally |

## kind's defaults — verified

- **Default StorageClass:** `standard (default)`, provisioner
  `rancher.io/local-path`, reclaim policy `Delete`, volume binding
  mode `WaitForFirstConsumer`, ReadWriteOnce only. Confirmed by
  three independent sources, including one running kind 0.33.0
  with kubectl 1.37.0. The provisioner image in kind 0.33.0 is
  `docker.io/kindest/local-path-provisioner:v20260820-69b56db7`,
  and volumes are directories on the node.
- **Ingress:** the ingress-nginx kind manifest sets `hostPort: 80`
  and `hostPort: 443` on the controller container (verified by
  reading the manifest), which is why the cluster config maps
  host ports 80/443 to the control-plane node. The controller
  Service is type LoadBalancer and gets no external IP on kind —
  that is expected, and the controller is reachable through the
  hostPort mapping, not the Service.
- **Ingress alternative noted:** kind's current ingress docs lead
  with cloud-provider-kind (v0.9.0+) providing native Ingress
  support with no third-party controller. These labs use
  ingress-nginx instead, because it is one `kubectl apply`, needs
  no extra daemon running alongside the cluster, and is still the
  documented path in ingress-nginx's own docs. If a future
  revision switches to cloud-provider-kind, Lab 00 and Lab 04
  need rewriting together.

## Why kind, not k3s or k3d

- **kind** is a Kubernetes SIGs project that runs conformance-grade
  upstream Kubernetes as Docker containers. It needs no VM, works
  the same on Linux, macOS (Docker Desktop), and Windows (Docker
  Desktop or WSL2), and is the tool the Kubernetes project itself
  uses to test Kubernetes. The cluster is disposable: `kind
  delete cluster` and recreate.
- **k3s** is a lightweight Kubernetes distribution that runs
  directly on the host. On Linux it is a real option, but on macOS
  and Windows it needs a VM, which is a second thing to install
  and maintain for a novice lab. It also diverges from upstream
  in small ways (its own networking and storage defaults) that
  would need explaining.
- **k3d** wraps k3s in Docker, so it solves the VM problem — but
  it is a third-party wrapper around a distribution, while kind is
  upstream Kubernetes itself. For a lab whose point is "learn
  Kubernetes", the upstream tool is the honest choice.

## Hardware floor — lab guidance, not a vendor spec

kind publishes no official minimum RAM or CPU for a cluster: its
only stated prerequisite is a container runtime. The floor in
these labs — **8 GB of RAM recommended (4 GB absolute minimum
for a single-node cluster), 4 CPU, 20 GB of free disk** — is the
lab author's guidance, derived from what the cluster actually
runs: three node containers (one control plane, two workers),
the ingress controller, and the demo app use roughly 4 GB while
running. On an 8 GB laptop the cluster runs but the laptop has
little headroom; on 16 GB it is comfortable. The check script
(`labs/00-setup/check-env.sh`) enforces the 8 GB recommendation
with a 7.5 GB byte threshold, because an "8 GB" laptop usually
reports slightly under 8 GiB of usable memory.

## What was validated locally

All of this ran on this machine on 2026-12-01, in a fresh venv
created from `requirements.txt` and `app/requirements.txt`:

- **pytest: 10 passed** (`app/tests` — index, health, readiness
  200/503, visit-counter persistence, `/info` without leaking
  secrets, ConfigMap file source, `/eat` allocation and input
  validation, missing-greeting startup crash).
- **kubeconform v0.8.0, `-kubernetes-version 1.37.0 -strict`:
  all 30 Kubernetes manifests pass** — every file under `labs/`
  except the kind cluster config. kubeconform validates against
  the published Kubernetes 1.37 JSON schemas, including required
  fields and unknown-field rejection.
- **YAML: 33 files parse** with `yaml.safe_load`, including all
  manifests, the kind config, and both workflow files (with the
  `.github` hidden-directory glob handled explicitly).
- **Shell: `bash -n` passes** on all 4 scripts (`check-env.sh`,
  `delete-cluster.sh`, `check-app.sh`, `verify.sh`).
- **Python: `py_compile` passes** on all `.py` files.
- **Grep clean** — no unfinished markers, filler text, or
  attribution to any AI tool in any file.
- **kubectl v1.37.3 downloaded and checksum-verified** (the
  `.sha256` file from dl.k8s.io contains only the bare hash, so
  the filename is added back before `sha256sum --check` — the
  same note is in Lab 00).

## Two real findings during the build

1. **`kubectl apply --dry-run=client` cannot run without a
   cluster.** It fetches the server's API group list and OpenAPI
   schema even for a client-side dry run, and fails with
   "connection refused" against a dummy kubeconfig — verified
   against kubectl v1.37.3, with and without `--validate=false`.
   The CI therefore does **not** use kubectl dry-run. kubeconform
   is the manifest validator: it validates against the published
   1.37 schemas and needs no cluster and no Docker. This is
   documented in the CI file itself.
2. **The demo app cached its greeting at startup.** The first
   version of `app.py` read the greeting once in `create_app()`,
   which meant a ConfigMap volume update would never show up
   without a restart — contradicting Lab 03's teaching that
   mounted ConfigMap files update live. A failing pytest case
   caught it. The app now validates the greeting at startup
   (still crashing hard when none is available — Lab 02's fault
   3) but resolves it fresh on every request. All 10 tests pass.

## What could NOT be verified

This machine has no Docker daemon (dockerd cannot start in this
sandbox — it dies on iptables/nft permissions), so **no kind
cluster was ever created here**:

- No live cluster creation, no `kubectl get nodes` output, no
  live ingress test, no live metrics-server install, no live
  AtomicRedTeam-style end-to-end run of any lab. Every command
  and every example output in the lab READMEs comes from the
  tools' own documentation and from the verified sources above,
  and is labelled as an example where it is one.
- The OOM fault's numbers (512 MB allocation against a 256Mi
  limit) are deterministic by construction — the allocation alone
  exceeds the limit — but the app's baseline memory use was not
  measured live, so the exact margin is not stated anywhere.
- The demo app's Dockerfile was verified by inspection only: the
  base image `python:3.12-slim` and the `pip install` step were
  not run here, and the image was never built. The Python code
  itself was tested (pytest, 10 passed), and `pip install -r
  app/requirements.txt` succeeded in a fresh venv.
- The `busybox` image used for the throwaway DNS pod in Lab 04
  is referenced without a tag (`:latest`), deliberately: it is a
  throwaway debug pod, not a deployed workload, and pinning a
  debug image would go stale.
- The first end-to-end Lab 00 run on a learner's machine is the
  real test of the cluster steps. Any divergence is an issue to
  file.
