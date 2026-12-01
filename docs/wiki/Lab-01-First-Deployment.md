# Lab 01 — First Deployment

Deploy the demo app with a Deployment and a Service, and learn to read what Kubernetes tells you about it.

| Time | Level | You need first |
| --- | --- | --- |
| About 45 minutes | Novice | Lab 00 — a running cluster, the app image loaded |

## Purpose

This is the healthy baseline. Every later lab breaks this app and you fix it — so first, know what "working" looks like, and know the three commands that show it.

## Concepts

- **A Deployment is a promise:** "keep two pods running this image." If a pod dies, the Deployment makes a new one. A rolling update replaces pods one at a time, so the app never goes down.
- **A Service is a stable address.** Pods come and go and their IPs change; the Service keeps one ClusterIP and forwards to whichever pods match its selector.
- **Three columns tell you the pod's health:** `READY 1/1` (the readiness probe passed), `STATUS Running`, `RESTARTS 0`. In Lab 02, all three will look different.
- **`kubectl describe` is where the reasons live.** The Events section (newest last) is the pod's history; when something breaks, the reason appears there first.

## Checkpoints

- `kubectl -n demo get pods` — 2 pods, `1/1 Running`, `0` restarts.
- `kubectl -n demo describe pod <name>` — all four Conditions True.
- `curl http://localhost:8080/health` (via port-forward) — `{"status": "ok"}`.
- Scaling to 4 and back to 2 works, and the replica count returns to 2.
- `bash ../../tools/check-app.sh` — all four checks PASS.

## Gotchas

- **`ImagePullBackOff` on the first deploy** usually means the image was never loaded into the cluster. Go back to Lab 00 step 8: `kind load docker-image crashloop-app:1.0.0 --name crashloop`.
- **A pod stuck in `ContainerCreating`** for more than a minute is usually the image pull or a volume mount. `kubectl describe pod` tells you which — read the Events section, not just the status column.
- **`kubectl get pods` without `-n demo`** shows the `default` namespace, which is empty. Every command in these labs needs `-n demo`.

Full steps: [labs/01-first-deployment/README.md](https://github.com/NetworkNerd1337/CrashLoopBackOff/blob/main/labs/01-first-deployment/README.md)

**Next:** [Lab 02 — CrashLoopBackOff](Lab-02-CrashLoopBackOff)
