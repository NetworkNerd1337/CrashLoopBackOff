# Lab 05 — Persistent Volumes

Give the app memory that outlives its pods — and learn the three
ways a volume claim can fail.

> **Purpose:** a pod's filesystem dies with the pod. Anything the
> app writes to its own container is gone when the container is
> replaced — including the visit counter. A PersistentVolumeClaim
> is how data survives. This lab proves it, then breaks it three
> ways.

| Time | Level | You need first |
| --- | --- | --- |
| About 45 minutes | Novice | Lab 04 — the app is healthy and reachable |

## The storage model, in one paragraph each

**A PersistentVolume (PV)** is a piece of real storage: a cloud
disk, an NFS share, or — on kind — a directory on the node. **A
PersistentVolumeClaim (PVC)** is a request for storage: "1 Gi,
ReadWriteOnce, class standard." **A StorageClass** names the
provisioner that creates volumes on demand. When you create a
PVC, the provisioner makes a PV and binds it to your claim; when
a pod mounts the claim, the volume appears at the mount path.

kind ships one StorageClass, `standard`, backed by the
local-path provisioner (`rancher.io/local-path`). It creates a
directory on the node for each volume. It supports
**ReadWriteOnce only**: one node can mount the volume at a time.
It deletes the volume — and the data — when the claim is deleted
(reclaim policy `Delete`). Those three facts explain all three
faults in this lab.

## Steps

### 1. Apply the claim and the new Deployment

From this directory:

```bash
kubectl apply -f manifests/
kubectl -n demo get pvc
kubectl -n demo rollout status deployment/crashloop-app
```

Expect the claim to be `Bound` within seconds. The Deployment
now has one replica (not two — see fault 3 for why) and mounts
the claim at `/data`, where the app keeps its visit counter.

Check the binding:

```bash
kubectl -n demo get pvc app-data
kubectl -n demo get pv
```

The PV was created by the provisioner; you never created it by
hand. That is dynamic provisioning: the claim asked, the class
provided.

### 2. Prove the data survives a pod restart

Visit the app a few times to build a counter:

```bash
kubectl -n demo port-forward service/crashloop-app 8080:80 &
curl http://localhost:8080/visits
curl http://localhost:8080/visits
curl http://localhost:8080/visits
```

Note the count (3, if you started from zero). Now delete the pod:

```bash
kubectl -n demo delete pod -l app=crashloop-app
kubectl -n demo get pods
```

The Deployment makes a new pod. Wait for it to be Ready, then:

```bash
curl http://localhost:8080/visits
```

The count continues from where it left off (4), because the new
pod mounted the same volume. Without the PVC, the counter would
have restarted at 1 — the container's filesystem died with the
old pod.

### 3. Prove the data survives a Deployment restart

```bash
kubectl -n demo rollout restart deployment/crashloop-app
kubectl -n demo rollout status deployment/crashloop-app
curl http://localhost:8080/visits
```

Still counting. The volume is independent of the pod that mounts
it.

### 4. Fault 1 — the StorageClass does not exist

First delete the working claim (the Deployment must go first, or
it will hold the claim):

```bash
kubectl -n demo delete deployment crashloop-app
kubectl -n demo delete pvc app-data
```

Note: deleting the PVC deleted the volume and the visit counter
with it (reclaim policy `Delete`). The counter is gone — that is
the price of deleting a claim, and it is worth seeing once.

```bash
kubectl apply -f broken/bad-storageclass.yaml
kubectl -n demo get pvc
```

Status: `Pending`, forever. There is no StorageClass called
`fast-ssd` in a kind cluster, so no provisioner can create the
volume. `describe` says so:

```bash
kubectl -n demo describe pvc app-data
```

The Events say: `storageclass.storage.k8s.io "fast-ssd" not
found`. Fix: delete the bad claim and re-apply the good one:

```bash
kubectl -n demo delete pvc app-data
kubectl apply -f manifests/pvc.yaml manifests/deployment.yaml
```

### 5. Fault 2 — the access mode the provisioner cannot provide

```bash
kubectl -n demo delete deployment crashloop-app
kubectl -n demo delete pvc app-data
kubectl apply -f broken/rwx.yaml
kubectl -n demo get pvc
```

Status: `Pending`, forever. The claim asks for ReadWriteMany —
many nodes mounting the same volume at once — and the local-path
provisioner only does ReadWriteOnce. The class is right, the size
is right, and the claim still never binds, because the provisioner
cannot provide what was asked for.

```bash
kubectl -n demo describe pvc app-data
```

The Events say the provisioner cannot satisfy the access mode.
Fix: delete the bad claim and re-apply the good manifests.

### 6. Fault 3 — two replicas sharing a ReadWriteOnce volume

```bash
kubectl apply -f manifests/pvc.yaml
kubectl apply -f broken/two-replicas.yaml
kubectl -n demo get pods
```

One pod runs; the other stays `Pending`. A ReadWriteOnce volume
can only be mounted by one node at a time, and the second pod
cannot attach the volume while the first holds it. `describe`
the pending pod:

```bash
kubectl -n demo describe pod <pending-pod-name>
```

The Events say: `FailedAttachVolume` (or `FailedMount`) — the
volume is already attached elsewhere. This is why the healthy
Deployment in this lab has one replica. The real fixes are: one
replica, a separate claim per replica (a StatefulSet's
`volumeClaimTemplates` does exactly that), or a storage system
that supports ReadWriteMany.

Fix: scale the Deployment to 1 replica, or re-apply
`manifests/deployment.yaml`:

```bash
kubectl apply -f manifests/deployment.yaml
kubectl -n demo get pods
```

## Expected output

- `kubectl -n demo get pvc` — `app-data`, `Bound`, 1Gi.
- `kubectl -n demo get pv` — one PV, `Bound`, provisioner
  `rancher.io/local-path`.
- The visit counter survives a pod delete and a rollout restart.
- `bash ../../tools/check-app.sh` — all four checks PASS.

## Check your work

- [ ] The claim binds, and you can say what created the PV.
- [ ] The visit counter survives deleting the pod.
- [ ] The visit counter survives a rollout restart.
- [ ] Fault 1: a claim for a nonexistent StorageClass stays
      Pending, and `describe pvc` names the missing class.
- [ ] Fault 2: a ReadWriteMany claim stays Pending on kind, and
      you can say why.
- [ ] Fault 3: two replicas sharing one RWO claim leave one pod
      Pending, and you can say what the real fixes are.
- [ ] You saw deleting a PVC delete its data, and you know the
      reclaim policy is the reason.

## Gotchas

- **Deleting a PVC deletes its data on kind.** Reclaim policy
  `Delete` means the volume — the directory on the node — is
  removed when the claim goes. In production, `Retain` exists
  precisely so a deleted claim does not destroy data by accident.
- **A claim in Pending blocks the pod that needs it.** The pod
  stays `Pending` with no container at all — there is nothing to
  `kubectl logs`. `describe pvc` is the diagnostic, not
  `describe pod`.
- **`WaitForFirstConsumer` means the volume is created late.**
  kind's `standard` class waits until a pod actually mounts the
  claim before provisioning. A claim with no pod stays Pending
  even when everything is correct — it binds when the pod
  arrives, not before. Do not "fix" a Pending claim that has no
  pod yet.
- **A volume is not a backup.** It survives a pod restart. It
  does not survive the node dying, the claim being deleted, or
  someone writing bad data into it. Backups are a separate
  concern, and no lab here pretends otherwise.
