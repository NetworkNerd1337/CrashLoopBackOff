# Lab 06: Observability and Debugging

See inside the cluster: logs, events, resource usage, and the difference between "alive" and "ready", plus a playbook for the day something breaks and you do not know why.

| Time | Level | You need first |
| --- | --- | --- |
| About 1 hour | Novice | Lab 05: the app is healthy, data is persistent |

## Purpose

Labs 02 to 05 each broke one thing and told you what it was. Real incidents do not come labelled. This lab is the toolkit for the unlabelled ones: what each signal means, where it lives, and the order to check them in.

## Concepts

- **The signals:** pod status (`get pods`), pod detail (`describe`, which shows Events and Last State), app output (`logs`), the dead container's output (`logs --previous`), namespace history (`get events`), resource usage (`kubectl top`, needs metrics-server), and looking inside (`kubectl exec`).
- **Readiness vs liveness:** a liveness failure means "dead", Kubernetes restarts the container. A readiness failure means "not ready", Kubernetes removes the pod from the Service and leaves it running. The same wrong probe path produces opposite symptoms, and the readiness failure is the quieter one: no restarts, no crashes, just `0/1` in the READY column and empty Endpoints.
- **metrics-server** (v0.9.1) provides `kubectl top`. On kind it needs the `--kubelet-insecure-tls` flag, because it cannot verify the kubelet's self-signed certificates.
- **The debugging playbook, in order:** get pods → describe pod → logs --previous → get events → check the wiring (Endpoints, selectors, Ingress backend, PVC, ConfigMap keys) → top pod → exec into the pod. Each step rules something out; do not skip steps.

## Checkpoints

- You can get logs for a pod by name and by label, live and historical, and you know when `--previous` matters.
- `kubectl top` works, and you can say what metrics-server is and why kind needs the `--kubelet-insecure-tls` flag.
- You can explain the difference between a liveness failure (restart) and a readiness failure (no traffic, no restart), and you saw both.
- You looked inside a running container with `kubectl exec` and confirmed the ConfigMap files and environment variables are there.
- You can recite the debugging playbook in order, without looking.

## Gotchas

- **Events expire.** After about an hour they are gone. If you are debugging something that happened yesterday, the events will not help you.
- **`kubectl top` shows usage, not limits.** A pod using 42Mi against a 256Mi limit is fine. A pod using 250Mi against a 256Mi limit is about to be OOMKilled.
- **Metrics take a minute to appear.** After installing metrics-server, `kubectl top` may say "metrics not available yet" for a minute or two.
- **A readiness failure is silent.** The only signs are `0/1` in the READY column and empty Endpoints. Check the READY column every time you check pod status.
- **`kubectl exec` is not a fix.** Anything you change inside a container is gone when the container is replaced. Write the fix into a manifest.

Full steps: [labs/06-observability-and-debugging/README.md](https://github.com/NetworkNerd1337/CrashLoopBackOff/blob/main/labs/06-observability-and-debugging/README.md)

**Next:** [Capstone](Capstone)
