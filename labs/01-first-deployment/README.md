# Lab 01 — First Deployment

Deploy the demo app with a Deployment and a Service, and learn to
read what Kubernetes tells you about it.

> **Purpose:** this is the healthy baseline. Every later lab
> breaks this app and you fix it — so first, know what "working"
> looks like, and know the three commands that show it.

| Time | Level | You need first |
| --- | --- | --- |
| About 45 minutes | Novice | Lab 00 — a running cluster, the app image loaded |

## What you are deploying

One app, three objects:

- **Namespace `demo`** — a boundary so the lab's objects do not
  mix with the cluster's own. Everything in this repo lives in
  `demo`.
- **Deployment `crashloop-app`** — two replicas of the Flask app
  from `app/`. A Deployment is a promise: "keep two pods running
  this image." If a pod dies, the Deployment makes a new one.
- **Service `crashloop-app`** — a stable address inside the
  cluster. Pods come and go and their IPs change; the Service
  keeps one address (a ClusterIP) and forwards to whichever pods
  match its selector.

The app itself: a Flask service with `/` (greeting, version, pod
name, visit count), `/health` (liveness), `/ready` (readiness),
`/visits` (a counter), `/info` (what the app can see), and `/eat`
(allocates memory — used in Lab 02). Read `../../app/app.py` before you
deploy it; the labs only make sense if you know what the app does.

```text
                    kubectl apply
                         |
                         v
              +---------------------+
              | Deployment          |   2 replicas
              |  crashloop-app      |
              +----------+----------+
                         |
              +----------+----------+
              | Pod  app-abcde       |   10.244.x.x:5000
              | Pod  app-fghij       |   10.244.x.x:5000
              +----------+----------+
                         |
              +----------+----------+
              | Service (ClusterIP) |   10.96.x.x:80 -> :5000
              +---------------------+
```

## Steps

### 1. Apply the manifests

From this directory:

```bash
kubectl apply -f manifests/
```

Three objects are created: the namespace, the Deployment, and
the Service. `kubectl apply` is declarative — you hand
Kubernetes the desired state, and it makes it so. (Re-running
the same command later is safe: apply is idempotent.)

### 2. Watch the rollout

```bash
kubectl -n demo rollout status deployment/crashloop-app
```

Expect `deployment "crashloop-app" successfully rolled out`.
Then look at what you have:

```bash
kubectl -n demo get pods
kubectl -n demo get deployments
kubectl -n demo get services
```

Expect output like this (example — names and IPs differ):

```text
NAME                             READY   STATUS    RESTARTS   AGE
crashloop-app-7d9f8b6c4d-abcde   1/1     Running   0          1m
crashloop-app-7d9f8b6c4d-fghij   1/1     Running   0          1m
```

`READY 1/1` means the container passed its readiness probe.
`STATUS Running` means the process is up. `RESTARTS 0` means it
has never crashed. Remember those three columns — in Lab 02,
all three will look different.

### 3. Read a pod's description

Pick one pod and describe it:

```bash
kubectl -n demo describe pod crashloop-app-7d9f8b6c4d-abcde
```

(Use your own pod name from step 2.) The interesting sections:

- **Containers:** the image, the ports, the environment, the
  resource requests and limits, and the probes.
- **Conditions:** `Initialized`, `Ready`, `ContainersReady`,
  `PodScheduled` — all True on a healthy pod.
- **Events:** the pod's history, newest last: `Scheduled`,
  `Pulled`, `Created`, `Started`. When something breaks, the
  Events section is where the reason appears first.

### 4. Read the logs

```bash
kubectl -n demo logs crashloop-app-7d9f8b6c4d-abcde
```

gunicorn's startup lines: two workers booting, listening on
`0.0.0.0:5000`. No errors. If you want to follow the log live,
add `-f` (like `tail -f`).

### 5. Reach the app

A ClusterIP Service is only reachable inside the cluster, so
forward it to your laptop:

```bash
kubectl -n demo port-forward service/crashloop-app 8080:80
```

In another terminal:

```bash
curl http://localhost:8080/
curl http://localhost:8080/health
curl http://localhost:8080/info
```

Expect JSON like this (example):

```json
{"app": "crashloop-app", "greeting": "Hello from Kubernetes!", "pod": "crashloop-app-7d9f8b6c4d-abcde", "version": "1.0.0", "visits": 0}
```

Stop the port-forward with Ctrl-C when you are done. Port-forward
is a debugging tool, not a deployment strategy — Lab 04 gives the
app a real front door.

### 6. Scale it, then scale it back

```bash
kubectl -n demo scale deployment/crashloop-app --replicas=4
kubectl -n demo get pods
kubectl -n demo scale deployment/crashloop-app --replicas=2
```

Four pods appear, then two go away. The Deployment is doing its
job: the replica count is a promise, and it keeps it. Notice the
pod names share a prefix (`crashloop-app-7d9f8b6c4d-`) and differ
in the last five characters — that prefix is the ReplicaSet's
hash, and the suffix is the pod's random name.

### 7. Change the greeting and roll it out

Edit `manifests/deployment.yaml`: change the APP_GREETING value
to something of your own, then:

```bash
kubectl apply -f manifests/deployment.yaml
kubectl -n demo rollout status deployment/crashloop-app
```

The Deployment does a rolling update: it creates new pods with
the new greeting and removes the old ones, one at a time, so the
app never goes down. Check with a fresh port-forward that the
greeting changed — then change it back, because the later labs
expect the original value.

## Expected output

- `kubectl -n demo get pods` — 2 pods, `1/1 Running`, `0`
  restarts.
- `kubectl -n demo get services` — `crashloop-app`, ClusterIP,
  port 80.
- `curl http://localhost:8080/` — the app JSON, greeting "Hello
  from Kubernetes!", version 1.0.0.
- `curl http://localhost:8080/health` — `{"status": "ok"}`.

## Check your work

- [ ] `kubectl -n demo get pods` — 2/2 Ready, Running, 0 restarts.
- [ ] `kubectl -n demo describe pod <name>` — all four Conditions True.
- [ ] `curl http://localhost:8080/health` — `{"status": "ok"}`.
- [ ] `curl http://localhost:8080/` — greeting "Hello from Kubernetes!".
- [ ] Scaling to 4 and back to 2 works, and the replica count
      returns to 2.
- [ ] `bash ../../tools/check-app.sh` — all four checks PASS.

## Gotchas

- **`ImagePullBackOff` on the first deploy** usually means the
  image was never loaded into the cluster. Go back to Lab 00
  step 8: `kind load docker-image crashloop-app:1.0.0 --name
  crashloop`. The manifests use `imagePullPolicy: IfNotPresent`,
  so Kubernetes will not try to download the image — it must
  already be on the nodes.
- **A pod stuck in `ContainerCreating`** for more than a minute
  is usually the image pull or a volume mount. `kubectl describe
  pod` tells you which — read the Events section, not just the
  status column.
- **`kubectl get pods` without `-n demo`** shows the `default`
  namespace, which is empty. Every command in these labs needs
  `-n demo` (or `kubectl config set-context --current
  --namespace=demo` to stop typing it).
- **Port-forward binds to your laptop.** If port 8080 is already
  in use, pick another: `kubectl port-forward service/... 8081:80`
  and curl port 8081 instead.
