# CrashLoopBackOff

Kubernetes, broken on purpose, then fixed.

This wiki is the map: where to start, what each lab covers, and a few reference pages. The full overview, prerequisites and setup notes are in the [README](https://github.com/NetworkNerd1337/CrashLoopBackOff#readme).

[![License](https://img.shields.io/badge/license-Apache--2.0-blue?style=flat)](https://github.com/NetworkNerd1337/CrashLoopBackOff/blob/main/LICENSE) [![CI](https://img.shields.io/github/actions/workflow/status/NetworkNerd1337/CrashLoopBackOff/ci.yml?branch=main&label=CI&style=flat)](https://github.com/NetworkNerd1337/CrashLoopBackOff/actions)

## Pick a path

| If you are… | Start here |
| --- | --- |
| New to Kubernetes entirely | [Lab 00: Setup](Lab-00-Setup) (do it first, then [Lab 01: First Deployment](Lab-01-First-Deployment)) |
| Want to know what CrashLoopBackOff means | [Lab 02: CrashLoopBackOff](Lab-02-CrashLoopBackOff) |
| Want to wire config into an app | [Lab 03: ConfigMaps and Secrets](Lab-03-ConfigMaps-and-Secrets) |
| Want to understand the cluster before touching anything | [The Reference Cluster](The-Reference-Cluster) |
| Looking something up | [Glossary](Glossary) or [Troubleshooting](Troubleshooting) |
| Want the whole journey in order | [Reading Order](Reading-Order) |

## The labs

One cluster, progressively broken and fixed. Every lab after Lab 00 breaks and fixes the same demo app on it.

| Lab | What you do | What you learn |
| --- | --- | --- |
| [00: Setup](Lab-00-Setup) | Install Docker, kind, kubectl; create the cluster | The toolchain, and how to prove it works |
| [01: First Deployment](Lab-01-First-Deployment) | Deploy the app with a Deployment and a Service | Deployments, Pods, Services, kubectl basics |
| [02: CrashLoopBackOff](Lab-02-CrashLoopBackOff) | Break the app five classic ways, diagnose each one | The diagnostic loop: describe → logs → events → fix |
| [03: ConfigMaps and Secrets](Lab-03-ConfigMaps-and-Secrets) | Wire config and secrets into the app, break the wiring | ConfigMaps, Secrets, envFrom, volume mounts |
| [04: Services and Ingress](Lab-04-Services-and-Ingress) | Networking: DNS, Service discovery, Ingress | ClusterIP, selectors, Endpoints, ingress routing |
| [05: Persistent Volumes](Lab-05-Persistent-Volumes) | Give the app storage that survives a pod restart | PVCs, StorageClasses, access modes, reclaim policy |
| [06: Observability and Debugging](Lab-06-Observability-and-Debugging) | Logs, events, metrics, probes, the debugging playbook | Seeing inside, readiness vs liveness |
| [Capstone](Capstone) | A four-fault incident, end to end | Everything, under pressure, with a report |

## The workflow

One loop, every lab: break it, read what Kubernetes says, find the fault, fix the manifest, prove the fix.

```mermaid
flowchart LR
    classDef code fill:#1A1A1A,stroke:#4ADE80,stroke-width:2px,color:#E5E5E5
    classDef gate fill:#1A1A1A,stroke:#C9A86A,stroke-width:2px,color:#E5E5E5
    classDef live fill:#0F2A4A,stroke:#38BDF8,stroke-width:2px,color:#E5E5E5
    classDef you fill:#14532D,stroke:#22C55E,stroke-width:2px,color:#E5E5E5
    BREAK[You: break the app]:::you --> SEE[kubectl shows what happened]:::live
    SEE --> FIND[Find the fault, describe, logs, events]:::gate
    FIND --> FIX[Fix the manifest, apply, prove it]:::code
    FIX --> BREAK
```

See [The Reference Cluster](The-Reference-Cluster) for the lab itself: its nodes, the demo app, networking, storage, and what "healthy" looks like.

## Answers

**Spoiler warning.** `labs/capstone/SOLUTIONS.md` names all four capstone faults and their fixes. Lab 02 ships `fixed/deployment.yaml`, the repaired manifest for each fault it has you diagnose, and Labs 03 to 05 keep the working manifests in `manifests/` next to the `broken/` ones, so listing a lab folder shows the intended end state.

Everything is on `main`; there is no solutions branch. Diagnose the capstone yourself before you open `SOLUTIONS.md`, and use `labs/capstone/verify.sh` to check your work.

Try each lab on your own first. Using these when you are truly stuck is fine.

## The series

This is one of six labs in the Cloud Ops Series. Same formula every time: one thing, built up lab by lab, on your laptop, for $0. Pick any of them, start at Lab 00, and go in order inside that repo. You don't need to have done the others first.

- [Breaking Prod](https://github.com/NetworkNerd1337/Breaking-Prod): network automation with Python, Netmiko and Ansible
- [Deploy on Friday](https://github.com/NetworkNerd1337/Deploy-on-Friday): CI/CD, shipping a Flask app through a real pipeline
- [State of Confusion](https://github.com/NetworkNerd1337/State-of-Confusion): Terraform and infrastructure as code, against LocalStack
- [Hallucination Station](https://github.com/NetworkNerd1337/Hallucination-Station): LLM apps on local models (RAG, evals, prompt injection)
- [Assume Breach](https://github.com/NetworkNerd1337/Assume-Breach): blue-team detection with Wazuh, Atomic Red Team and Sigma
- **CrashLoopBackOff** (this repo): Kubernetes, broken on purpose

More series live on the [Learning Labs](https://ryanthomashuff.com/learning-labs/) page.
