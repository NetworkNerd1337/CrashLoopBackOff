# Lab 04: Services and Ingress

Give the app a front door: how Services find pods, how DNS works inside the cluster, and how an Ingress routes the outside world to the right Service.

Lab 01's port-forward was a debugging trick, and a real app needs a real address. This is the networking spine of the repo (Service discovery, DNS and Ingress), plus three faults that each break a different link in the chain.

Roughly an hour, novice level. Lab 03 should be done, with the app healthy and the ingress controller installed.

## Background

- **Service**: a stable virtual IP (ClusterIP) and a DNS name (`crashloop-app.demo.svc.cluster.local`). It forwards to pods whose labels match its selector. The list of matching pods is the Endpoints object; an empty Endpoints list means the Service has nothing to forward to.
- **DNS**: every Service gets a DNS name inside the cluster, served by CoreDNS. If a pod cannot resolve a name, the problem is DNS or the Service name; not the app.
- **Ingress**: routing rules ("host app.local, path /, send it to Service crashloop-app"). An Ingress does nothing on its own: a controller (ingress-nginx, installed in Lab 00) reads it and configures itself. The `ingressClassName: nginx` field is what tells this controller the Ingress is its job.
- **The three faults:** a selector that matches no pods (empty Endpoints, the app never reached); a targetPort nothing listens on (connection refused with endpoints present); an Ingress backend naming a Service that does not exist (a 503 from nginx with a healthy app behind it).

## Self-check

- The Service has two endpoints, and you can say what an Endpoints object is.
- DNS resolution works from inside the cluster for both the short name and the fully qualified name.
- `curl http://app.local/` works through the Ingress.
- Fault 1: empty Endpoints, found with `kubectl get endpoints`.
- Fault 2: connection refused with endpoints present, found by comparing targetPort with containerPort.
- Fault 3: a 503 from nginx with a healthy app, found in the Ingress backend name.
- `bash ../../tools/check-app.sh`: all four checks PASS.

## Watch out for

- **An Ingress without a controller is a wish, not a route.** The object applies fine and does nothing. If `curl http://app.local/` fails and the Ingress looks right, check the controller first.
- **`ingressClassName` matters.** An Ingress with no class, or the wrong class, is ignored by the controller.
- **`/etc/hosts` is per-machine.** `app.local` resolves on your laptop because you added it there. Inside the cluster, use the Service DNS name instead.
- **A Service's ClusterIP is only reachable inside the cluster.** Curling it from your laptop fails. That is why Lab 01 used port-forward and this lab uses Ingress.

Full steps: [labs/04-services-and-ingress/README.md](https://github.com/NetworkNerd1337/CrashLoopBackOff/blob/main/labs/04-services-and-ingress/README.md)

**Next:** [Lab 05: Persistent Volumes](Lab-05-Persistent-Volumes)
