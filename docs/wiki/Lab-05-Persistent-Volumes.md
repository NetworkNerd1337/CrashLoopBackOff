# Lab 05 — Persistent Volumes

Give the app memory that outlives its pods — and learn the three ways a volume claim can fail.

| Time | Level | You need first |
| --- | --- | --- |
| About 45 minutes | Novice | Lab 04 — the app is healthy and reachable |

## Purpose

A pod's filesystem dies with the pod. Anything the app writes to its own container is gone when the container is replaced — including the visit counter. A PersistentVolumeClaim is how data survives. This lab proves it, then breaks it three ways.

## Concepts

- **A PersistentVolume (PV)** is a piece of real storage. **A PersistentVolumeClaim (PVC)** is a request for storage. **A StorageClass** names the provisioner that creates volumes on demand. The claim asks, the class provides.
- **kind's `standard` class** uses the local-path provisioner (`rancher.io/local-path`): a directory on the node. It supports ReadWriteOnce only, and it deletes the volume when the claim is deleted (reclaim policy `Delete`). Those three facts explain all three faults.
- **The three faults:** a StorageClass that does not exist (the claim stays Pending, `describe pvc` names the missing class); an access mode the provisioner cannot provide (ReadWriteMany on a provisioner that only does ReadWriteOnce — Pending forever); two replicas sharing one ReadWriteOnce volume (one pod runs, the other stays Pending with FailedAttachVolume).
- **`WaitForFirstConsumer` means the volume is created late.** The `standard` class waits until a pod actually mounts the claim before provisioning. A claim with no pod stays Pending even when everything is correct — it binds when the pod arrives, not before.

## Checkpoints

- The claim binds, and you can say what created the PV.
- The visit counter survives deleting the pod.
- The visit counter survives a rollout restart.
- Fault 1: a claim for a nonexistent StorageClass stays Pending, and `describe pvc` names the missing class.
- Fault 2: a ReadWriteMany claim stays Pending on kind, and you can say why.
- Fault 3: two replicas sharing one RWO claim leave one pod Pending, and you can say what the real fixes are.
- You saw deleting a PVC delete its data, and you know the reclaim policy is the reason.

## Gotchas

- **Deleting a PVC deletes its data on kind.** Reclaim policy `Delete` means the volume is removed when the claim goes. In production, `Retain` exists precisely so a deleted claim does not destroy data by accident.
- **A claim in Pending blocks the pod that needs it.** The pod stays `Pending` with no container at all — there is nothing to `kubectl logs`. `describe pvc` is the diagnostic, not `describe pod`.
- **A volume is not a backup.** It survives a pod restart. It does not survive the node dying, the claim being deleted, or someone writing bad data into it.

Full steps: [labs/05-persistent-volumes/README.md](https://github.com/NetworkNerd1337/CrashLoopBackOff/blob/main/labs/05-persistent-volumes/README.md)

**Next:** [Lab 06 — Observability and Debugging](Lab-06-Observability-and-Debugging)
