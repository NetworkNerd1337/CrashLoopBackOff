# Roadmap

Ideas for where CrashLoopBackOff goes next. Everything here is
**planned**, not promised — each item is a future lab or a future
improvement to an existing one.

## Planned

- **Helm charts** — package the demo app as a Helm chart, and
  teach values, templating, and `helm upgrade` as the way a real
  team ships the same app to more than one cluster.
- **GitOps with Argo CD** — the manifests in this repo become the
  desired state in Git, and Argo CD keeps the cluster in sync
  with it. The capstone's "someone applied bad manifests" becomes
  a story about review and rollback instead.
- **Multi-node and high availability** — a three-control-plane
  kind cluster, etcd quorum, and what happens when a control-plane
  node dies. The labs so far have one control plane; this one
  removes it.
- **Network policies** — default-deny, then allow only the
  traffic the app needs. A lab about the firewall inside the
  cluster, and the day it blocks something it should not.
- **Autoscaling (HPA)** — a HorizontalPodAutoscaler on CPU, a
  load generator, and watching the replica count move. The other
  side of the resource story from Lab 02's OOM kill.
- **A cloud track** — the same app and the same manifests on a
  managed cluster (GKE Autopilot, EKS, or AKS free tier), and what
  changes when the nodes are not yours: LoadBalancers that get
  real IPs, StorageClasses that are real disks, and a bill.
- **Pod disruption budgets and rolling-update strategy** —
  `maxUnavailable`, `maxSurge`, and keeping the app up while it
  changes. The other half of Lab 01's rolling update.
- **Jobs and CronJobs** — one-off work and scheduled work: a
  database migration as a Job, the visit-counter backup as a
  CronJob, and what happens when a Job fails.
