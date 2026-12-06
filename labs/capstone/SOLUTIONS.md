# Capstone solutions

**Spoilers.** This page names all four faults and their fixes. If you haven't tried the capstone yet, close this tab and go diagnose them yourself. Looking things up in Labs 01 to 06 is allowed. Reading this first just means you'll learn less.

Still here? Good. The faults are layered, so each one hides the next. Fix them in this order.

## 1. The image tag doesn't exist

File: `broken/deployment.yaml`. The container asks for `crashloop-app:v9.9.9`, which was never built, so the pods sit in `ImagePullBackOff`. It's the same fault as Lab 02, now buried under three others. Nothing else can be checked until a pod runs, which is why it comes first.

Fix: use the image the app was built as, `crashloop-app:1.0.0`.

## 2. The Service selector matches no pods

File: `broken/service.yaml`. The pods are labelled `app: crashloop-app`, but the Service selects `app: crashloop-web`. It has no endpoints, so no traffic reaches the app even after the image is fixed. `kubectl -n demo get endpoints crashloop-app` shows it.

Fix: change the selector to `app: crashloop-app`.

## 3. The claim asks for a StorageClass that doesn't exist

File: `broken/pvc.yaml`. A kind cluster has no StorageClass called `fast-ssd`, so the claim stays `Pending` and the pods that need it never start. You only see this once the image fault is gone and the pods try to start.

Fix: remove `storageClassName` to take kind's default class (`standard`), or set it to `standard` explicitly. A PVC's `storageClassName` can't be edited in place, so delete the claim and re-apply it.

## 4. The Ingress points at a Service that doesn't exist

File: `broken/ingress.yaml`. The backend names `crashloop-web`, but the Service is `crashloop-app`. The Ingress applies cleanly and the controller accepts it, which is why this one is sneaky. Even with the other three fixed, `http://app.local/` returns a 502 or 503 from nginx until the backend is corrected.

Fix: point the backend at Service `crashloop-app`, port 80.

## When you're done

Run `bash verify.sh`. All six checks should pass. Then write the incident report from `templates/incident-report.md`: the timeline, the four root causes, how you found each one, and what you'd change so it doesn't happen again.
