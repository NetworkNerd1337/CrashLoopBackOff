# CrashLoopBackOff

Kubernetes, broken on purpose, then fixed.

You run a real Kubernetes cluster on your laptop with kind, deploy a small app, and break it every classic way: a bad image tag, a crashing command, a missing variable, an OOM kill, a wrong probe, a miswired Service, a claim that never binds. Then you diagnose and fix each one. It's written for novice to intermediate folks. Everything runs on real tools, nothing is simulated, and it costs $0.

## The series

This is one of six labs in the Cloud Ops Series. Same formula every time: one thing, built up lab by lab, on your laptop, for $0. Pick any of them, start at Lab 00, and go in order inside that repo. You don't need to have done the others first.

- [Breaking Prod](https://github.com/NetworkNerd1337/Breaking-Prod): network automation with Python, Netmiko and Ansible
- [Deploy on Friday](https://github.com/NetworkNerd1337/Deploy-on-Friday): CI/CD, shipping a Flask app through a real pipeline
- [State of Confusion](https://github.com/NetworkNerd1337/State-of-Confusion): Terraform and infrastructure as code, against LocalStack
- [Hallucination Station](https://github.com/NetworkNerd1337/Hallucination-Station): LLM apps on local models (RAG, evals, prompt injection)
- [Assume Breach](https://github.com/NetworkNerd1337/Assume-Breach): blue-team detection with Wazuh, Atomic Red Team and Sigma
- **CrashLoopBackOff** (this repo): Kubernetes, broken on purpose

More series live on the [Learning Labs](https://ryanthomashuff.com/learning-labs/) page.

## Who this is for

- Anyone who has stared at `CrashLoopBackOff` in a terminal and
  wanted to know what it actually means, and how to fix it.
- Developers who deploy to Kubernetes (or want to) and have only
  ever run `kubectl apply` and hoped.
- Anyone curious about Kubernetes who would rather learn it by
  breaking a cluster they own than by reading about it.

You do not need a cloud account, a server, or any hardware beyond
a laptop. You need a laptop with enough memory to run a small
cluster: see the limit below, and an internet connection
for the one-time downloads.

## How it fits together

There is one cluster, and every lab after Lab 00 breaks and fixes
the same demo app on it:

- **kind**: Kubernetes in Docker. Three nodes (one control
  plane, two workers), each a Docker container running real
  upstream Kubernetes v1.37.0. kind is the tool the Kubernetes
  project itself uses to test Kubernetes.
- **crashloop-app**: a small Flask service in `app/`, with
  endpoints for health, readiness, a visit counter, and memory
  allocation. It is deliberately breakable: its configuration
  comes from the environment, its data lives in a volume, and its
  probes check paths it actually serves, so every fault in the
  labs is a configuration fault, not a code fault.
- **ingress-nginx**: the ingress controller, installed in Lab
  00, so the app has a real front door at `http://app.local/`.

The labs follow one spine; the same cluster, progressively
broken and fixed:

| Lab | What you do | What you learn |
| --- | --- | --- |
| [00: Setup](labs/00-setup/README.md) | Install Docker, kind, kubectl; create the cluster | The toolchain, and how to prove it works |
| [01: First Deployment](labs/01-first-deployment/README.md) | Deploy the app with a Deployment and a Service | Deployments, Pods, Services, kubectl basics |
| [02: CrashLoopBackOff](labs/02-crash-loop-backoff/README.md) | Break the app five classic ways, diagnose each one | The diagnostic loop: describe → logs → events → fix |
| [03: ConfigMaps & Secrets](labs/03-configmaps-and-secrets/README.md) | Wire config and secrets into the app, break the wiring | ConfigMaps, Secrets, envFrom, volume mounts |
| [04: Services & Ingress](labs/04-services-and-ingress/README.md) | Networking: DNS, Service discovery, Ingress | ClusterIP, selectors, Endpoints, ingress routing |
| [05: Persistent Volumes](labs/05-persistent-volumes/README.md) | Give the app storage that survives a pod restart | PVCs, StorageClasses, access modes, reclaim policy |
| [06: Observability & Debugging](labs/06-observability-and-debugging/README.md) | Logs, events, metrics, probes, the debugging playbook | Seeing inside, readiness vs liveness |
| [Capstone](labs/capstone/README.md) | A four-fault incident, end to end | Everything, under pressure, with a report |

Each lab is self-contained: its own README, its own files, and a
a closing check so you know when you are done.

## Prerequisites

| Tool | Version | Notes |
| --- | --- | --- |
| Linux (or WSL2 on Windows) | Ubuntu 22.04+ / Debian 12+ recommended | Docker runs natively on Linux; macOS needs Docker Desktop |
| Docker Engine | 24+ | `docker run hello-world` must work |
| kind | 0.33.0 | `kind version`; the labs pin v0.33.0 / Kubernetes v1.37.0 |
| kubectl | 1.37.3 | Within one minor version of the cluster (1.36 to 1.38) |
| Python | 3.11+ | `python3 --version`; only for the helper tests |
| RAM | 8 GB minimum, 16 GB recommended | Three node containers plus the ingress controller |
| Disk | 20 GB free | Node images, the app image, cluster volumes |
| Git | any recent | For cloning |

Lab 00 walks through all of this and includes a script that checks
each item and tells you what is missing.

Install the Python packages once (for the app's tests and the
repo's own checks):

```bash
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
```

## Cost: $0

Everything here is free. kind, kubectl, Kubernetes, ingress-nginx,
metrics-server, Flask, and Docker are free software on your own
machine. There is no cloud bill, no license server, no trial that
expires. The reading and the exercises are free and always will be.

One limit up front: **this is a real cluster, and a real cluster
wants real memory.** Three node containers plus the ingress
controller and the demo app want about 4 GB while running, and the
recommended floor is 8 GB of RAM so your laptop still has room to
breathe. On an 8 GB laptop it runs, but close other heavy programs
first. On 16 GB it's comfortable. There's no lighter way to run the
real thing, and I'm not going to swap in a cut-down substitute.

Second one: kind needs a working Docker daemon, so no Docker means
no cluster. CI checks the manifests with kubeconform against the
published Kubernetes 1.37 schemas (kubectl's client dry-run can't
run without a reachable API server) and runs the app's tests with
pytest. A full Lab 00 run on a fresh machine is still the real test,
so if a step doesn't behave the way the lab says, open an issue.

## How to start

```bash
git clone https://github.com/NetworkNerd1337/CrashLoopBackOff.git
cd CrashLoopBackOff
```

Then open [Lab 00: Setup](labs/00-setup/README.md) and go in order.
The labs build on each other; skipping ahead works, but you will miss
the part where the pieces connect.

## Free, and not for sale

This project exists because the knowledge to run Kubernetes should
not be locked behind a paywall or a certification. Nothing here is
sold. If it helps you, the best way to pay it back is to share it
with someone who needs it, or to open an issue when something is
wrong: see [CONTRIBUTING.md](CONTRIBUTING.md).

## Answers

**Spoiler warning.** `labs/capstone/SOLUTIONS.md` names all four capstone faults and their fixes. Lab 02 ships `fixed/deployment.yaml`, the repaired manifest for each fault it has you diagnose, and Labs 03 to 05 keep the working manifests in `manifests/` next to the `broken/` ones, so listing a lab folder shows the intended end state.

Everything is on `main`; there is no solutions branch. Diagnose the capstone yourself before you open `SOLUTIONS.md`, and use `labs/capstone/verify.sh` to check your work.

Try each lab on your own first. Using these when you are truly stuck is fine.

## Contributing

Found a mistake, a command that failed, or a confusing explanation?
Open an issue: that is how the labs get better. See
[CONTRIBUTING.md](CONTRIBUTING.md) for how. Never paste credentials,
tokens, or real IP addresses or hostnames into an issue.

## License

Apache License 2.0, see [LICENSE](LICENSE).

Copyright 2026 Ryan Thomas Huff.
