# Lab 06 — Observability and Debugging

See inside the cluster: logs, events, resource usage, and the
difference between "alive" and "ready" — plus a playbook for the
day something breaks and you do not know why.

> **Purpose:** Labs 02–05 each broke one thing and told you what
> it was. Real incidents do not come labelled. This lab is the
> toolkit for the unlabelled ones: what each signal means, where
> it lives, and the order to check them in.

| Time | Level | You need first |
| --- | --- | --- |
| About 1 hour | Novice | Lab 05 — the app is healthy, data is persistent |

## The signals, and where they live

| Signal | Command | What it tells you |
| --- | --- | --- |
| Pod status | `kubectl get pods` | Running, Pending, CrashLoopBackOff, restarts |
| Pod detail | `kubectl describe pod` | Events, last state, exit code, probe failures |
| App output | `kubectl logs` | What the app itself said |
| Dead container's output | `kubectl logs --previous` | What it said before it died |
| Namespace history | `kubectl get events --sort-by=.lastTimestamp` | Everything recent, in order |
| Resource usage | `kubectl top pod` / `kubectl top node` | Actual CPU and memory |
| Inside a container | `kubectl exec -it <pod> -- sh` | Look around by hand |

None of these is the answer on its own. Together, in order, they
are the debugging playbook below.

## Steps

### 1. Logs: current, previous, and following

Current logs — what the running container is saying now:

```bash
kubectl -n demo logs -l app=crashloop-app --tail=20
```

(`-l` selects by label, so you do not need a pod name. With two
replicas it errors and asks you to pick one — add
`--prefix` or pick a pod by name. That error is itself a lesson:
a label selects a set, and `logs` wants one container.)

The dead container's logs — what it said before it died:

```bash
kubectl -n demo logs <pod-name> --previous
```

Right now the app is healthy, so `--previous` may say "previous
terminated container not found". That is fine — the flag matters
in Lab 02's faults, where the current container has barely
started and the evidence is in the dead one.

Following logs live:

```bash
kubectl -n demo logs -f <pod-name>
```

Add `--since=5m` to see only the last five minutes, or
`--tail=50` for the last fifty lines. Then curl the app a few
times and watch the access lines appear.

### 2. Events: the namespace's recent history

```bash
kubectl -n demo get events --sort-by=.lastTimestamp
```

Events are Kubernetes' own diary: scheduling, pulling, starting,
probe failures, OOM kills, each with a count and an age. They
expire after about an hour, so they are for recent debugging,
not for history. When a pod misbehaves, read its events before
anything else — Lab 02's faults all announced themselves here
first.

### 3. Resource usage: install metrics-server

`kubectl top` needs the metrics server, which kind does not ship.
Install it (metrics-server v0.9.1):

```bash
kubectl apply -f https://github.com/kubernetes-sigs/metrics-server/releases/download/v0.9.1/metrics-server-v0.9.1/components.yaml
```

On kind, the metrics server cannot verify the kubelet's
self-signed certificates, so it needs one extra flag. Patch the
deployment to add it:

```bash
kubectl -n kube-system patch deployment metrics-server \
  --type=json \
  -p='[{"op": "add", "path": "/spec/template/spec/containers/0/args/-", "value": "--kubelet-insecure-tls"}]'
```

Wait for it to be ready, then:

```bash
kubectl top pods -n demo
kubectl top nodes
```

Expect output like this (example — numbers differ):

```text
NAME                             CPU(cores)   MEMORY(bytes)
crashloop-app-7d9f8b6c4d-abcde   3m           42Mi
```

`3m` is 3 millicores; `42Mi` is the actual memory in use. Compare
that with the Deployment's requests (100m CPU, 128Mi memory) and
limits (500m CPU, 256Mi memory): the app uses far less than its
request, which is normal for an idle demo. The request is what
the scheduler reserves, not what the app uses. If usage ever
approaches the limit, that is the warning before an OOMKill —
Lab 02's fault 4, visible in advance.

### 4. Readiness vs liveness: the same mistake, a different symptom

Apply the Deployment whose readiness probe points at the
nonexistent path `/healthz`:

```bash
kubectl apply -f manifests/deployment-readiness.yaml
kubectl -n demo get pods
```

The pods are `Running` — but `READY` says `0/1`, and the restart
count stays at 0. The liveness probe (`/health`) passes, so the
container is never restarted. The readiness probe (`/healthz`)
fails, so the pod is never marked Ready — and the Service sends
it no traffic:

```bash
kubectl -n demo get endpoints crashloop-app
```

Empty. The app is alive and receiving nothing. Compare with Lab
02's fault 5, where the same wrong path on the *liveness* probe
restarted the pod in a loop. Same mistake, opposite symptom:

| Probe | Fails | Kubernetes does |
| --- | --- | --- |
| Liveness | App is "dead" | Restarts the container |
| Readiness | App is "not ready" | Removes it from the Service, leaves it running |

A readiness failure is quieter and harder to notice — the pods
look fine in `get pods` unless you read the READY column. That
is why the READY column exists.

Restore the healthy Deployment:

```bash
kubectl apply -f ../../labs/01-first-deployment/manifests/deployment.yaml
kubectl -n demo rollout status deployment/crashloop-app
```

(Note: Lab 03's ConfigMap Deployment and Lab 05's PVC
Deployment are also valid "healthy" states. Lab 01's is the
simplest, and the capstone rebuilds the full stack itself.)

### 5. Inside a container

```bash
kubectl -n demo exec -it <pod-name> -- sh
```

You are now inside the container (as the `app` user — the image
runs non-root). Look around:

```sh
env | grep APP_
ls /config
cat /proc/self/status | grep -i vmrss
```

`env` shows the environment the ConfigMap provided. `/config`
shows the mounted files. The memory reading is the container's
own view of itself. Exit with Ctrl-D. `exec` is for looking, not
for fixing — anything you change inside a container dies with
the container, and the fix belongs in a manifest.

### 6. The debugging playbook

When something is broken and you do not know why, run this
order. Do not skip steps — each one rules something out.

1. **`kubectl get pods -n demo`** — what is the status, and how
   many restarts? The status names the category of fault.
2. **`kubectl describe pod <name>`** — read the Events and the
   Last State. Exit code, OOMKilled, probe failure, image pull
   error, config error — the reason is usually here.
3. **`kubectl logs <name> --previous`** — what did the dead
   container say? If there is no previous container, read the
   current logs.
4. **`kubectl get events --sort-by=.lastTimestamp`** — what else
   happened around the same time? A node problem shows up here,
   not in one pod.
5. **Check the wiring, not the app** — Endpoints (`kubectl get
   endpoints`), the Service selector, the Ingress backend, the
   PVC status, the ConfigMap keys. Most "the app is down" reports
   are wiring faults.
6. **`kubectl top pod`** — is it a resource problem? Memory
   climbing toward the limit means an OOMKill is coming.
7. **`kubectl exec` into the pod** — last resort. Look at the
   environment, the files, the process list. If the pod is
   healthy inside, the fault is outside it.

Write the playbook down somewhere you will find it at 2 a.m. —
that is when you will need it.

## Expected output

- `kubectl top pods -n demo` — CPU and memory for the app pods.
- `kubectl top nodes` — CPU and memory for the three nodes.
- The readiness-fault Deployment shows `0/1 Running` with 0
  restarts and empty Endpoints; the healthy Deployment shows
  `1/1` with endpoints present.
- `bash ../../tools/check-app.sh` — all four checks PASS (after
  restoring the healthy Deployment).

## Check your work

- [ ] You can get logs for a pod by name and by label, live and
      historical, and you know when `--previous` matters.
- [ ] `kubectl top` works, and you can say what metrics-server
      is and why kind needs the `--kubelet-insecure-tls` flag.
- [ ] You can explain the difference between a liveness failure
      (restart) and a readiness failure (no traffic, no restart),
      and you saw both.
- [ ] You looked inside a running container with `kubectl exec`
      and confirmed the ConfigMap files and environment variables
      are there.
- [ ] You can recite the debugging playbook in order, without
      looking.

## Gotchas

- **Events expire.** After about an hour they are gone. If you
  are debugging something that happened yesterday, the events
  will not help you — logs and a proper monitoring setup would.
  That is a real limitation, not a lab artefact.
- **`kubectl top` shows usage, not limits.** A pod using 42Mi
  against a 256Mi limit is fine. A pod using 250Mi against a
  256Mi limit is about to be OOMKilled. The gap is the signal.
- **Metrics take a minute to appear.** After installing
  metrics-server, `kubectl top` may say "metrics not available
  yet" for a minute or two. Wait, then try again.
- **A readiness failure is silent.** No restarts, no crashes,
  no errors in the logs. The only signs are `0/1` in the READY
  column and empty Endpoints. Check the READY column every time
  you check pod status.
- **`kubectl exec` is not a fix.** Anything you change inside a
  container is gone when the container is replaced. If you find
  the fix by hand inside a pod, write it into a manifest and
  apply it — otherwise the next restart brings the fault back.
