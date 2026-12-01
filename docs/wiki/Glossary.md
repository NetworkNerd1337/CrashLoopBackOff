# Glossary

Terms used in these labs, in plain language.

| Time | Level | You need first |
| --- | --- | --- |
| — | — | — |

- **Cluster** — the whole Kubernetes system: the control plane plus the worker nodes. Here, three Docker containers run by kind.
- **ClusterIP** — the virtual IP a Service gets inside the cluster. Only reachable from inside the cluster.
- **ConfigMap** — a Kubernetes object holding non-sensitive configuration as key-value pairs. Pods read it as environment variables or as files.
- **Container** — a process running in its own isolated filesystem and network namespace, from an image. A pod holds one or more containers.
- **Control plane** — the brain of the cluster: the API server, etcd (the database), the scheduler, and the controller-manager. In kind, it runs as one node container.
- **CrashLoopBackOff** — a pod status: the container keeps crashing, and the kubelet waits longer between restarts each time (the "backoff"). A symptom, never a diagnosis.
- **Deployment** — a promise to keep a number of identical pods running. It owns a ReplicaSet, which owns the pods. Rolling updates and rollbacks go through the Deployment.
- **Endpoints** — the list of pod IPs a Service forwards to. Empty Endpoints means the Service matches no pods.
- **Image** — a packaged filesystem and entrypoint for a container: the app code plus everything it needs to run. Here, `crashloop-app:1.0.0`.
- **ImagePullBackOff** — a pod status: the kubelet cannot get the container image (wrong tag, no registry, no network). The container never starts, so there are no logs.
- **Ingress** — routing rules for traffic from outside the cluster: host and path → Service. An Ingress does nothing without a controller to enforce it.
- **Ingress controller** — the component that reads Ingress objects and configures a load balancer or proxy. Here, ingress-nginx.
- **kind** — Kubernetes in Docker: a tool that runs a whole Kubernetes cluster as Docker containers. The cluster in these labs.
- **kubectl** — the command-line client for talking to a Kubernetes cluster.
- **kubelet** — the agent on each node that runs containers, enforces resource limits, and runs probes.
- **Liveness probe** — a check that answers "is this container alive?" If it fails, Kubernetes restarts the container.
- **Namespace** — a boundary inside a cluster that groups objects. These labs use `demo`.
- **Node** — a machine (here, a container) that runs pods. One control-plane node, two workers in this lab.
- **OOMKilled** — a container termination reason: the kernel's out-of-memory killer ended the container for exceeding its memory limit. Exit code 137.
- **PersistentVolume (PV)** — a piece of real storage in the cluster, created by a provisioner when a claim asks for it.
- **PersistentVolumeClaim (PVC)** — a request for storage: size, access mode, StorageClass. A pod mounts a claim, not a volume directly.
- **Pod** — the smallest unit Kubernetes runs: one or more containers sharing a network and storage. Pods are disposable; Deployments replace them.
- **Probe** — a check Kubernetes runs against a container: liveness (alive?) or readiness (ready for traffic?). HTTP GET, TCP socket, or a command.
- **Readiness probe** — a check that answers "is this container ready for traffic?" If it fails, the pod is removed from the Service's Endpoints — but not restarted.
- **ReplicaSet** — the object a Deployment owns that keeps the right number of pod copies running. You rarely touch it directly.
- **Resource limit** — a hard ceiling on what a container may use (CPU, memory). Exceeding the memory limit gets the container OOMKilled.
- **Resource request** — what the scheduler reserves for a container when placing it on a node. The scheduler uses requests, not limits, to decide fit.
- **Rolling update** — replacing pods one at a time with a new version, so the app never goes down.
- **Secret** — a Kubernetes object holding sensitive data as base64-encoded key-value pairs. Same shape as a ConfigMap, treated as sensitive. Base64 is not encryption.
- **Selector** — a set of labels a Service (or Deployment) uses to find its pods. A selector that matches nothing is the most common Service fault.
- **Service** — a stable address (ClusterIP) and DNS name in front of a set of pods, selected by labels.
- **StorageClass** — a named provisioner and its settings. A PVC names a class; the class's provisioner creates the volume. kind ships `standard`.
- **Volume** — storage mounted into a container at a path. A pod's own filesystem is temporary; a volume outlives the pod (or not, depending on the type).

**Next:** [Roadmap](Roadmap)
