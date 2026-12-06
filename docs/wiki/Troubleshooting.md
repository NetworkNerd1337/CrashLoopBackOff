# Troubleshooting

Failure modes people actually hit in these labs: the symptom, the likely cause, and what to try. If yours isn't here, open an issue; that's how this page grows.

| Time | Level | You need first |
| --- | --- | --- |
| none | none | none |

## A node stays NotReady after cluster creation

**Symptom:** `kubectl get nodes` shows a node `NotReady` minutes after `kind create cluster`.

**Cause:** usually the node container is still starting, or the machine is short on memory.

**Fix:** wait another minute and look again. If it persists, check Docker has enough memory (Docker Desktop: Settings → Resources, at least 8 GB) and check the node container's logs: `docker logs crashloop-control-plane`.

## `ImagePullBackOff` on the first deploy

**Symptom:** pods stuck in `ImagePullBackOff` right after `kubectl apply -f manifests/` in Lab 01.

**Cause:** the image was never loaded into the kind nodes. The manifests use `imagePullPolicy: IfNotPresent`, so Kubernetes will not download it.

**Fix:** from the repository root, `docker build -t crashloop-app:1.0.0 app/` and `kind load docker-image crashloop-app:1.0.0 --name crashloop`, then delete the pods so the Deployment recreates them.

## A pod is stuck in `ContainerCreating` for more than a minute

**Symptom:** the pod never leaves `ContainerCreating`.

**Cause:** usually the image pull or a volume mount. Read the Events section of `kubectl describe pod`; it names the blocker.

**Fix:** follow what the event says. Image problems are the previous entry; volume problems are Lab 05.

## `CrashLoopBackOff` and you do not know why

**Symptom:** pods in `CrashLoopBackOff`, restarts climbing.

**Cause:** unknown until you look, four different faults in Lab 02 share this status.

**Fix:** run the diagnostic loop in order: `kubectl describe pod` (Events and Last State, exit code), then `kubectl logs <pod> --previous` (the dead container's log). The exit code narrows it: 1 is a generic failure, 127 is "command not found", 137 is OOMKilled.

## The app answers on port-forward but not through the Ingress

**Symptom:** `curl http://localhost:8080/` works, `curl http://app.local/` does not.

**Cause:** one link in the Ingress chain is broken: the controller is not running, the Ingress has no class or a wrong backend, the Service has no endpoints, or `app.local` is not in `/etc/hosts`.

**Fix:** check in order: `kubectl -n ingress-nginx get pods` (controller Running?), `kubectl -n demo get ingress` (CLASS column says `nginx`?), `kubectl -n demo get endpoints crashloop-app` (two IPs?), and `grep app.local /etc/hosts` (the entry exists?).

## The Ingress returns 503

**Symptom:** `curl http://app.local/` returns `503 Service Temporarily Unavailable` from nginx.

**Cause:** the Ingress backend names a Service that does not exist, or the Service it names has no endpoints.

**Fix:** `kubectl -n demo describe ingress crashloop-app` and check the backend service name; `kubectl -n demo get endpoints crashloop-app` and check the list is not empty. Lab 04, fault 3, is exactly this.

## A PVC stays Pending

**Symptom:** `kubectl get pvc` shows `Pending` and never binds.

**Cause:** one of three things. The StorageClass does not exist; the access mode cannot be provided (ReadWriteMany on kind); or the class uses `WaitForFirstConsumer` and no pod has mounted the claim yet, in which case it binds when the pod arrives, and nothing is wrong.

**Fix:** `kubectl describe pvc app-data` and read the Events. It names the problem. If the Events say nothing and no pod uses the claim, create the pod first.

## `kubectl top` says "metrics not available yet"

**Symptom:** `kubectl top pods` errors after installing metrics-server.

**Cause:** metrics-server has just started and has not scraped anything yet, or the `--kubelet-insecure-tls` patch was not applied.

**Fix:** wait a minute and try again. If it persists, check the deployment has the flag: `kubectl -n kube-system get deployment metrics-server -o yaml | grep kubelet-insecure-tls`. If the flag is missing, apply the patch from Lab 06 step 3.

## `kubectl apply --dry-run=client` fails with "connection refused"

**Symptom:** running the dry-run from an old version of these docs (or from memory) errors with `failed to download openapi` or `unable to recognize`.

**Cause:** `kubectl apply` fetches the server's API group list and OpenAPI schema even for a client-side dry run. Without a reachable API server it cannot work; this is a kubectl behaviour, not a problem with the manifests.

**Fix:** do not use kubectl dry-run without a cluster. Manifest validation in this repo is kubeconform (see the CI workflow), which validates against the published Kubernetes 1.37 schemas and needs no cluster.

## The visit counter resets

**Symptom:** `/visits` starts counting from 1 again after you deleted something.

**Cause:** the counter lives in the volume, and the volume lives only as long as the claim. Deleting the PVC deletes the volume and the data (reclaim policy `Delete`).

**Fix:** none: the data is gone. That is the lesson of Lab 05, not a bug. In the capstone it is intentional, and the incident report should say so.

## `kind create cluster` fails halfway

**Symptom:** cluster creation errors partway through, often on the image pull.

**Cause:** usually a network interruption while pulling the ~1 GB node image, or Docker running out of disk.

**Fix:** `kind delete cluster --name crashloop` and try again. A half-created cluster is not worth debugging. Check free disk first (`df -h`; the labs want 20 GB free).

**Next:** [Roadmap](Roadmap)
