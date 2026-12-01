# Capstone — The Friday Incident

Everything at once: the demo app is broken in four ways, nobody
tells you what they are, and the fix is due before the demo. Use
everything from Labs 00–06.

> **Purpose:** the labs so far broke one thing at a time and told
> you what it was. Real incidents do not. This capstone is a
> realistic one: four faults, layered so each hides the next, and
> a report to write when it is over — because fixing it is only
> half the job.

| Time | Level | You need first |
| --- | --- | --- |
| About 2 hours | Intermediate | Labs 00–06 — all of them |

## The situation

It is Friday afternoon. Someone — a teammate, a bad merge, a
Friday deploy, the story does not matter — applied a set of
manifests to the cluster, and the demo app is down. The manifests
are in `broken/`. Your job:

1. Diagnose all four faults, in an order that makes sense.
2. Fix them, one at a time, proving each fix before moving on.
3. Verify the whole app end to end with `verify.sh`.
4. Write the incident report (`templates/incident-report.md`).

## Steps

### 1. Set the scene

Start from a clean slate so the broken state is the only state:

```bash
kubectl -n demo delete deployment crashloop-app --ignore-not-found
kubectl -n demo delete service crashloop-app --ignore-not-found
kubectl -n demo delete ingress crashloop-app --ignore-not-found
kubectl -n demo delete pvc app-data --ignore-not-found
kubectl -n demo delete configmap app-config --ignore-not-found
kubectl -n demo delete secret app-secret --ignore-not-found
```

Then apply the broken manifests:

```bash
kubectl apply -f broken/
kubectl -n demo get pods
kubectl -n demo get pvc
kubectl -n demo get ingress
```

The app is down. Four things are wrong. Nothing tells you which
four.

### 2. Diagnose, in order

Work from the bottom up — the order that unhides each fault:

1. **Can a pod start at all?** `kubectl get pods` and
   `kubectl describe pod`. One fault stops pods from starting.
   Fix that one first, because nothing else can be checked until
   a pod runs.
2. **Can the pod get its storage?** `kubectl get pvc` and
   `kubectl describe pvc`. One fault keeps the claim Pending,
   and the pod that needs it never starts. You only see this
   fault clearly once the first one is fixed.
3. **Can traffic reach the pods?** `kubectl get endpoints`.
   One fault leaves the Service with no endpoints. The pods can
   be healthy and the app still unreachable.
4. **Can the outside world reach the Service?** `curl
   http://app.local/` and `kubectl describe ingress`. One fault
   is in the Ingress backend. It is the last thing you can check,
   because it only matters once everything behind it works.

For each fault, write down: what you observed, which command
showed it, and what the output said. That is the incident
report's evidence — collect it as you go, not afterwards.

### 3. Fix, one at a time

Fix a fault, prove the fix, then move on. The fixes are all
manifest edits — change the wrong value to the right one, apply
it, and check:

- A pod that could not start now starts (`kubectl get pods`).
- A claim that was Pending is now Bound (`kubectl get pvc`).
- A Service with no endpoints now has two (`kubectl get
  endpoints`).
- An Ingress that returned 503 now serves the app (`curl
  http://app.local/`).

The correct values are all in the earlier labs: the image tag
from Lab 01, the StorageClass from Lab 05, the selector from Lab
01, the backend Service from Lab 04. Do not guess them — go and
look.

### 4. Verify end to end

```bash
bash verify.sh
```

Six checks: replicas ready, Service endpoints, PVC Bound,
Ingress address, the app through the Ingress, and the visit
counter still counting. All six must PASS. If any fails,
something is still broken — go back to step 2.

### 5. Write the incident report

Fill in `templates/incident-report.md`: what happened, the
timeline, the four root causes, how each fault was found, the
fixes, and — the most useful section — what would have caught
each fault earlier. A check in CI, a review step, a validation
command: one per fault if you can.

Then copy the finished report somewhere you will keep it. In a
real team, this report is the deliverable; the fixed cluster is
just the prerequisite.

## Expected output

- `bash verify.sh` — all six checks PASS.
- `curl http://app.local/` — the app JSON.
- `curl http://app.local/visits` — a counter that keeps counting.
- A completed incident report with four root causes and four
  "would have caught it earlier" items.

## Check your work

- [ ] You diagnosed all four faults and can name each one
      without looking at `broken/`.
- [ ] You fixed them in an order that makes sense, and you can
      say why that order.
- [ ] `bash verify.sh` — all six checks PASS.
- [ ] The incident report is complete: timeline, four root
      causes, how each was found, fixes, and prevention.
- [ ] The app is healthy: `bash ../../tools/check-app.sh` — all
      four checks PASS.

## Gotchas

- **The faults hide each other.** The storage fault is invisible
  until the image fault is fixed; the Ingress fault is invisible
  until the Service fault is fixed. That layering is deliberate
  — it is how real incidents behave.
- **Do not fix everything at once and then check.** If you
  change four files and the app works, you do not know which
  change fixed what — and your incident report will be guesswork.
  One fix, one proof, then the next.
- **The visit counter resets in this capstone.** Step 1 deletes
  the PVC, which deletes the volume and the counter (reclaim
  policy `Delete`, Lab 05). `verify.sh` only checks that the
  counter counts, not what it counts from. That is intentional:
  the counter's history was collateral damage of the incident,
  and the report should say so.
