# Reading Order

Read the labs in order. They build on each other — each one breaks and fixes the app the previous one built.

| Time | Level | You need first |
| --- | --- | --- |
| About 8 hours total | Novice to intermediate | A laptop with 8 GB of RAM, Docker, and an internet connection |

## The order

1. [The Reference Cluster](The-Reference-Cluster) — what the lab is, before you build it.
2. [Lab 00 — Setup](Lab-00-Setup) — install Docker, kind, kubectl; create the cluster. About 1 hour.
3. [Lab 01 — First Deployment](Lab-01-First-Deployment) — deploy the app, read what Kubernetes tells you. About 45 minutes.
4. [Lab 02 — CrashLoopBackOff](Lab-02-CrashLoopBackOff) — break the app five classic ways, diagnose each one. About 1 hour.
5. [Lab 03 — ConfigMaps and Secrets](Lab-03-ConfigMaps-and-Secrets) — wire config and secrets in, break the wiring. About 45 minutes.
6. [Lab 04 — Services and Ingress](Lab-04-Services-and-Ingress) — DNS, Service discovery, Ingress. About 1 hour.
7. [Lab 05 — Persistent Volumes](Lab-05-Persistent-Volumes) — storage that survives a pod restart. About 45 minutes.
8. [Lab 06 — Observability and Debugging](Lab-06-Observability-and-Debugging) — logs, events, metrics, the debugging playbook. About 1 hour.
9. [Capstone](Capstone) — a four-fault incident, end to end. About 2 hours.

## If you are short on time

Do Labs 00, 01, and 02. You will have a working cluster, a deployed app, and the diagnostic loop that fixes the most common failure in Kubernetes. That is the core of the whole series. Labs 03–06 and the capstone are where the skill becomes a practice.

## If you already know Kubernetes

Skim Lab 00 for the cluster layout, then start at Lab 02. The five-fault diagnostic walkthrough and the Lab 06 readiness-vs-liveness comparison are the parts most likely to be new.

**Next:** [The Reference Cluster](The-Reference-Cluster)
