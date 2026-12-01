# CrashLoopBackOff

Learn Kubernetes by breaking a real cluster on purpose — and fixing it.

CrashLoopBackOff is a set of hands-on labs for **novice to intermediate** learners. You stand up a real Kubernetes cluster on your laptop with kind, deploy a small demo app, then break that app in every classic way — a bad image tag, a crashing command, a missing variable, an out-of-memory kill, a wrong probe, a miswired Service, a claim that never binds — and learn to diagnose and fix each one. Every lab runs against real tools. Nothing here is simulated, and nothing here costs money.

It is the sixth and final lab in the series, after [Breaking Prod](https://github.com/NetworkNerd1337/Breaking-Prod) (network automation), [Deploy on Friday](https://github.com/NetworkNerd1337/Deploy-on-Friday) (CI/CD), [State of Confusion](https://github.com/NetworkNerd1337/State-of-Confusion) (Terraform), [Hallucination Station](https://github.com/NetworkNerd1337/Hallucination-Station) (LLM apps), and [Assume Breach](https://github.com/NetworkNerd1337/Assume-Breach) (blue-team detection): the first automated a network, the second automated shipping, the third automated the cloud, the fourth built the app that answers questions, the fifth defended all of it, and this one runs all of it — on Kubernetes.

[![Labs](https://img.shields.io/badge/labs-8-brightgreen?style=flat)](Contents) [![Cost](https://img.shields.io/badge/cost-%240-brightgreen?style=flat)](Contents) [![License](https://img.shields.io/badge/license-Apache--2.0-blue?style=flat)](https://github.com/NetworkNerd1337/CrashLoopBackOff/blob/main/LICENSE) [![CI](https://img.shields.io/github/actions/workflow/status/NetworkNerd1337/CrashLoopBackOff/ci.yml?branch=main&label=CI&style=flat)](https://github.com/NetworkNerd1337/CrashLoopBackOff/actions)

## Who this is for

- Anyone who has stared at `CrashLoopBackOff` in a terminal and wanted to know what it actually means — and how to fix it.
- Developers who deploy to Kubernetes (or want to) and have only ever run `kubectl apply` and hoped.
- Anyone curious about Kubernetes who would rather learn it by breaking a cluster they own than by reading about it.

You do not need a cloud account, a server, or any hardware beyond a laptop. You need a laptop with enough memory to run a small cluster — 8 GB minimum, 16 GB recommended — and an internet connection for the one-time downloads.

## Pick a path

| If you are… | Start here |
| --- | --- |
| New to Kubernetes entirely | [Lab 00 — Setup](Lab-00-Setup) (do it first, then [Lab 01 — First Deployment](Lab-01-First-Deployment)) |
| Want to know what CrashLoopBackOff means | [Lab 02 — CrashLoopBackOff](Lab-02-CrashLoopBackOff) |
| Want to wire config into an app | [Lab 03 — ConfigMaps and Secrets](Lab-03-ConfigMaps-and-Secrets) |
| Want to understand the cluster before touching anything | [The Reference Cluster](The-Reference-Cluster) |
| Looking something up | [Glossary](Glossary) or [Troubleshooting](Troubleshooting) |
| Want the whole journey in order | [Reading Order](Reading-Order) |

## The labs

One cluster, progressively broken and fixed. Every lab after Lab 00 breaks and fixes the same demo app on it.

| Lab | What you do | What you learn |
| --- | --- | --- |
| [00 — Setup](Lab-00-Setup) | Install Docker, kind, kubectl; create the cluster | The toolchain, and how to prove it works |
| [01 — First Deployment](Lab-01-First-Deployment) | Deploy the app with a Deployment and a Service | Deployments, Pods, Services, kubectl basics |
| [02 — CrashLoopBackOff](Lab-02-CrashLoopBackOff) | Break the app five classic ways, diagnose each one | The diagnostic loop: describe → logs → events → fix |
| [03 — ConfigMaps and Secrets](Lab-03-ConfigMaps-and-Secrets) | Wire config and secrets into the app, break the wiring | ConfigMaps, Secrets, envFrom, volume mounts |
| [04 — Services and Ingress](Lab-04-Services-and-Ingress) | Networking: DNS, Service discovery, Ingress | ClusterIP, selectors, Endpoints, ingress routing |
| [05 — Persistent Volumes](Lab-05-Persistent-Volumes) | Give the app storage that survives a pod restart | PVCs, StorageClasses, access modes, reclaim policy |
| [06 — Observability and Debugging](Lab-06-Observability-and-Debugging) | Logs, events, metrics, probes, the debugging playbook | Seeing inside, readiness vs liveness |
| [Capstone](Capstone) | A four-fault incident, end to end | Everything, under pressure, with a report |

## The workflow

One loop, every lab: break it, read what Kubernetes says, find the fault, fix the manifest, prove the fix.

```mermaid
flowchart LR
    classDef code fill:#1A1A1A,stroke:#4ADE80,stroke-width:2px,color:#E5E5E5
    classDef gate fill:#1A1A1A,stroke:#C9A86A,stroke-width:2px,color:#E5E5E5
    classDef live fill:#0F2A4A,stroke:#38BDF8,stroke-width:2px,color:#E5E5E5
    classDef you fill:#14532D,stroke:#22C55E,stroke-width:2px,color:#E5E5E5
    BREAK[You — break the app]:::you --> SEE[kubectl shows what happened]:::live
    SEE --> FIND[Find the fault — describe, logs, events]:::gate
    FIND --> FIX[Fix the manifest, apply, prove it]:::code
    FIX --> BREAK
```

See [The Reference Cluster](The-Reference-Cluster) for the lab itself: its nodes, the demo app, networking, storage, and what "healthy" looks like.

## Current state

| Item | State |
| --- | --- |
| Labs | v1 shipped — Labs 00–06 and the capstone, all eight |
| Reference cluster | kind v0.33.0, Kubernetes v1.37.0, one control plane + two workers, ingress-nginx v1.15.1 — all on your laptop |
| CI | Passing on `main` |
| Wiki | This wiki — pages live in `docs/wiki/`, published on push to `main` |

## Free, and not for sale

This project exists because the knowledge to run Kubernetes should not be locked behind a paywall or a certification. Nothing here is sold. If it helps you, the best way to pay it back is to share it with someone who needs it, or to open an issue when something is wrong.

## Where this wiki comes from

These pages live in the repository under `docs/wiki/`, and a workflow (`.github/workflows/wiki.yml`) publishes them here on every push to `main`. That means edits made in the wiki editor are overwritten — to fix a page, edit the file in `docs/wiki/` and open a pull request. See [Maintaining This Wiki](Maintaining-This-Wiki).

**Next:** [The Reference Cluster](The-Reference-Cluster)
