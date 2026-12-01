# Lab 02 — CrashLoopBackOff

Break the app in the five classic ways, and learn the diagnostic
loop that fixes all of them.

> **Purpose:** this lab is the reason the repo is called what it
> is. `CrashLoopBackOff` is the status you will see more than any
> other in a Kubernetes career, and it is never the diagnosis — it
> is the symptom. The diagnosis is always one command away, and
> this lab teaches you which one.

| Time | Level | You need first |
| --- | --- | --- |
| About 1 hour | Novice | Lab 01 — a healthy app you can break |

## The diagnostic loop

Every fault in this lab is found the same way, in this order:

1. **`kubectl get pods`** — what is the status? `Running`,
   `CrashLoopBackOff`, `ImagePullBackOff`, `Pending`,
   `CreateContainerConfigError` — each one narrows the search.
2. **`kubectl describe pod <name>`** — what happened? Read the
   **Events** section (newest last) and the **Last State** of the
   container: the exit code and the reason (`Error`, `OOMKilled`,
   `Completed`).
3. **`kubectl logs <name>`** — what did the app say? If the
   container is running, this is the current log.
4. **`kubectl logs <name> --previous`** — what did the *last*
   container say before it died? This is the command people
   forget, and it is the one that solves most crashes: the dead
   container's log is still there, one flag away.
5. **`kubectl get events --sort-by=.lastTimestamp`** — the whole
   namespace's recent history, when one pod's events are not
   enough.

The loop is the skill. The five faults are just five chances to
practice it. For each fault: apply it, run the loop, write down
what you found, then fix it.

A note on timing: after a crash, the kubelet waits before
restarting — 10 seconds, then 20, then 40, doubling up to 5
minutes. That wait is the "BackOff" in CrashLoopBackOff. It is
deliberate: a container that crashes instantly would otherwise
restart thousands of times a minute. Do not wait it out — the
logs are there immediately.

## The five faults

Each fault is a complete Deployment in `broken/`. Applying one
replaces the healthy Deployment (same name, same namespace).
After each fault, restore the healthy app with:

```bash
kubectl apply -f fixed/deployment.yaml
kubectl -n demo rollout status deployment/crashloop-app
```

### Fault 1 — the image tag does not exist

```bash
kubectl apply -f broken/bad-image.yaml
kubectl -n demo get pods
```

Status: `ImagePullBackOff` (or `ErrImagePull` first, then
`ImagePullBackOff`). The kubelet cannot find
`crashloop-app:v9.9.9` — it was never built — and it will not
silently use another tag.

Diagnose:

```bash
kubectl -n demo describe pod <name>
```

The Events say it plainly: `Failed to pull image
"crashloop-app:v9.9.9": rpc error ... not found` or `pull access
denied`. There are no logs to read — the container never started,
so `kubectl logs` has nothing to say. That is itself a clue: no
logs means the container never ran.

Fix: apply `fixed/deployment.yaml` (tag 1.0.0).

**The lesson:** an image reference is a promise that the image
exists somewhere the node can reach. A typo in a tag is a typo
that only shows up at deploy time. Pin your tags, and check them
in CI — this repo's CI validates the manifests, which is exactly
the kind of check that catches this before it reaches a cluster.

### Fault 2 — the container's command exits immediately

```bash
kubectl apply -f broken/bad-command.yaml
kubectl -n demo get pods
```

Status: `CrashLoopBackOff`, with `RESTARTS` climbing. The
container's `command:` replaces the image's entrypoint with a
shell one-liner that prints a line and exits with code 1 — so the
container starts, exits, restarts, exits again.

Diagnose:

```bash
kubectl -n demo describe pod <name>
kubectl -n demo logs <name> --previous
```

`describe` shows **Last State: Terminated, Reason: Error, Exit
Code: 1**. `logs --previous` shows the dead container's output:
`starting the app...` and nothing else — the app never ran, the
command did. Compare with `logs` (the current container), which
shows the same line again: the loop is visible in the logs.

Fix: apply `fixed/deployment.yaml` (no `command:` at all — the
image's own entrypoint runs gunicorn).

**The lesson:** `command:` and `args:` override what the image
does. They are powerful and easy to get wrong, and a container
that exits immediately is almost always a bad command, a missing
binary, or a bad entrypoint. The exit code is the clue: 1 is a
generic failure, 127 is "command not found", 137 is the OOM-killer
(see fault 4).

### Fault 3 — the required environment variable is missing

```bash
kubectl apply -f broken/missing-env.yaml
kubectl -n demo get pods
```

Status: `CrashLoopBackOff`. This one looks identical to fault 2
from the outside — same status, same climbing restarts. The cause
is different, and only the logs show it.

Diagnose:

```bash
kubectl -n demo logs <name> --previous
```

The traceback ends in a `KeyError: 'APP_GREETING'`. The app
reads its greeting at startup and crashes when it is not set —
by design, so a missing configuration fails loudly instead of
serving a wrong default. The Deployment in this fault sets
`APP_VERSION` but never sets `APP_GREETING`.

Fix: apply `fixed/deployment.yaml` (which sets APP_GREETING).

**The lesson:** two faults can share a status and have nothing
else in common. `CrashLoopBackOff` tells you the container keeps
dying; it never tells you why. The logs do. And: an app that
fails at startup on missing configuration is a feature, not a
bug — it turns a silent misconfiguration into a loud, diagnosable
crash. Lab 03 is about wiring that configuration correctly.

### Fault 4 — the app runs out of memory

```bash
kubectl apply -f broken/oom.yaml
kubectl -n demo get pods
```

Status: `CrashLoopBackOff` again — third time, third cause. This
fault sets `ALLOCATE_MB=512` (the app holds 512 MB at startup)
while the pod's memory limit is 256Mi.

Diagnose:

```bash
kubectl -n demo describe pod <name>
```

**Last State: Terminated, Reason: OOMKilled, Exit Code: 137.**
`OOMKilled` means the kernel's out-of-memory killer ended the
container because the pod exceeded its memory limit. The logs
show nothing useful — the app was killed mid-startup, not by an
error in its own code.

Fix: apply `fixed/deployment.yaml` (no ALLOCATE_MB, limit back
to 256Mi).

**The lesson:** a memory limit is a hard ceiling, enforced by
the kernel, not by the app. When a container is OOMKilled, the
fix is either a bigger limit or less memory use — and you decide
which by measuring, not guessing. `kubectl top pod` (Lab 06)
shows actual usage. Setting a limit below what the app needs is
a configuration fault, not an app bug — and it is invisible until
the app actually uses the memory.

### Fault 5 — the liveness probe checks a path that does not exist

```bash
kubectl apply -f broken/bad-liveness.yaml
kubectl -n demo get pods
```

Status: `CrashLoopBackOff` — fourth distinct cause, same status.
The app serves `/health`, but this Deployment's liveness probe
checks `/healthz`, which does not exist. The probe gets a 404,
Kubernetes decides the container is dead, and restarts it.

Diagnose:

```bash
kubectl -n demo describe pod <name>
kubectl -n demo logs <name>
```

`describe` shows `Liveness probe failed: HTTP probe failed with
statuscode: 404` in the Events, and a climbing restart count.
But `logs` shows a healthy app — gunicorn started fine, no
errors, no traceback. The app is fine. The probe is wrong. That
combination (restarts + clean logs) is the signature of a probe
fault: Kubernetes is killing a healthy container because it is
asking the wrong question.

Fix: apply `fixed/deployment.yaml` (liveness probe on `/health`).

**The lesson:** a probe is a contract between you and
Kubernetes: "this path, on this port, means alive." If the
contract is wrong, Kubernetes enforces it anyway. Probes must
test what the app actually serves — and the app's endpoints are
in `../../app/app.py`, not in your memory of them. Lab 06 shows the
other half: a readiness probe that fails the same way, with a
completely different symptom.

## Expected output

After each fault and its fix, the app is healthy again:

- `kubectl -n demo get pods` — 2 pods, `1/1 Running`, `0`
  restarts (after the fix; restarts climb while a fault is live).
- `bash ../../tools/check-app.sh` — all four checks PASS.

## Check your work

- [ ] For each of the five faults, you can say what the status
      was, what `describe` showed, and what the logs (or the
      absence of logs) proved.
- [ ] You used `kubectl logs --previous` at least once and can
      say why it matters.
- [ ] You can explain the difference between `ImagePullBackOff`
      (the container never started) and `CrashLoopBackOff` (the
      container started and died).
- [ ] You can explain what `OOMKilled` and exit code 137 mean.
- [ ] The app is healthy again: `bash ../../tools/check-app.sh`
      passes all four checks.

## Gotchas

- **The restart delay grows.** After several crashes, the
  kubelet waits up to 5 minutes between restarts. Do not sit and
  watch the status — the evidence (logs, events) is available
  immediately. If you need a fresh crash right away, `kubectl -n
  demo delete pod <name>` makes the Deployment create a new one.
- **`kubectl logs` without `--previous` shows the current
  container only.** If the current container just started and has
  not logged anything yet, the output is empty — that does not
  mean there is nothing to see. `--previous` is the dead
  container's log.
- **Two faults can look identical.** Faults 2, 3, 4, and 5 all
  show `CrashLoopBackOff`. Never diagnose from the status column
  alone.
- **A pod in CrashLoopBackOff still has a name you can use.**
  `kubectl logs` and `kubectl describe` work on a pod in any
  state — you do not need it to be Running to inspect it.
