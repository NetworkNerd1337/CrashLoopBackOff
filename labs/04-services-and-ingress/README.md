# Lab 04: Services and Ingress

Give the app a front door: how Services find pods, how DNS works inside the cluster, and how an Ingress routes the outside world to the right Service.

Lab 01's port-forward was a debugging trick, and a real app needs a real address. This is the networking spine of the repo (Service discovery, DNS and Ingress), plus three faults that each break a different link in the chain.

Roughly an hour, novice level. Lab 03 should be done, with the app healthy and the ingress controller installed.

## How the pieces fit

```text
  your laptop                      cluster
  ----------                       -------
  curl http://app.local/  ---->  [ingress-nginx controller]
                                      |  Ingress: host app.local
                                      v  -> Service crashloop-app:80
                                 [Service: ClusterIP]
                                      |  selector app: crashloop-app
                                      v
                                 [Pod :5000]  [Pod :5000]
```

- **Service**: a stable virtual IP (ClusterIP) and a DNS name
  (`crashloop-app.demo.svc.cluster.local`). It forwards to pods
  whose labels match its selector. The list of matching pods is
  the Endpoints object; an empty Endpoints list means the Service
  has nothing to forward to.
- **DNS**: every Service gets a DNS name inside the cluster,
  served by CoreDNS. Pods resolve Service names to ClusterIPs.
  If a pod cannot resolve a name, the problem is DNS or the
  Service name: not the app.
- **Ingress**: a set of routing rules ("host app.local, path /,
  send it to Service crashloop-app"). An Ingress does nothing on
  its own: a controller (here ingress-nginx, installed in Lab 00)
  reads it and configures itself. The `ingressClassName: nginx`
  field is what tells this controller the Ingress is its job.

A note on ingress-nginx: the project was archived in 2026, so it won't get new releases. The version pinned here (v1.15.1) is fine for a throwaway local kind cluster, and nothing in these labs needs anything newer. Gateway API is where the ecosystem is heading, so if you build something real after this, look there first.

## Steps

### 1. Apply the Service and the Ingress

From this directory:

```bash
kubectl apply -f manifests/
```

The Deployment from Lab 03 is still running; this lab only adds
the Service (same as Lab 01) and the Ingress. Check both:

```bash
kubectl -n demo get services
kubectl -n demo get ingress
kubectl -n demo get endpoints crashloop-app
```

`get endpoints` should list two pod IPs. If it is empty, stop
here: an empty Endpoints list is the symptom of fault 1, and
you will see it again below.

### 2. Test DNS from inside the cluster

Start a throwaway pod and ask it to resolve the Service name:

```bash
kubectl -n demo run dns-test --image=busybox --rm -it --restart=Never -- nslookup crashloop-app
```

Expect the Service's ClusterIP in the answer (example: `Address:
10.96.x.x`). Then resolve the fully qualified name too:

```bash
kubectl -n demo run dns-test --image=busybox --rm -it --restart=Never -- nslookup crashloop-app.demo.svc.cluster.local
```

Same answer. The pattern is
`<service>.<namespace>.svc.cluster.local`, and every pod in the
cluster can use it. `--rm` deletes the pod when you exit, so
nothing is left behind.

### 3. Reach the app through the Ingress

The Ingress answers for host `app.local`. Your laptop does not
know that name, so add it to `/etc/hosts` (on Linux and macOS;
on Windows, `C:\Windows\System32\drivers\etc\hosts`):

```text
127.0.0.1 app.local
```

Then:

```bash
curl http://app.local/
curl http://app.local/health
```

Expect the app JSON. The request went: your laptop → port 80 on
the control-plane node (the extraPortMappings from Lab 00) →
the ingress-nginx controller (hostPort 80) → the Ingress rule →
the Service → a pod. If it works, the whole chain works.

### 4. Fault 1; the Service selector matches no pods

```bash
kubectl apply -f broken/wrong-selector.yaml
kubectl -n demo get endpoints crashloop-app
```

The Endpoints list is empty. The Service exists, the pods exist,
and nothing connects them: the selector says `app:
crashloop-web` while the pods are labelled `app: crashloop-app`.

```bash
curl http://app.local/
```

It hangs, then fails: the controller has an Ingress rule pointing
at the Service, the Service has no endpoints, and there is
nowhere to send the request. Note the failure mode: no error from
the app, because the app was never reached. `kubectl get
endpoints` is the one command that shows this fault directly.

Fix: re-apply `manifests/service.yaml`, then confirm the
Endpoints list has two IPs again.

### 5. Fault 2 (the Service forwards to the wrong port

```bash
kubectl apply -f broken/wrong-port.yaml
kubectl -n demo get endpoints crashloop-app
```

The Endpoints list has two IPs) the selector is right this
time. But `targetPort: 9999` sends traffic to a port nothing
listens on (the app listens on 5000):

```bash
curl http://app.local/
```

Connection refused. The failure looks like the app is down, but
the app is healthy: the Service is delivering traffic to the
wrong port. `kubectl describe service` shows the port mapping;
compare `port: 80` with `targetPort: 9999` and then with the
container's `containerPort: 5000` in the Deployment.

Fix: re-apply `manifests/service.yaml`.

### 6. Fault 3; the Ingress points at a Service that does not exist

```bash
kubectl apply -f broken/wrong-backend.yaml
curl http://app.local/
```

The Ingress applies cleanly: Kubernetes does not check that the
backend Service exists when you apply it. The controller accepts
the rule and has nowhere to send traffic, so nginx answers with a
`503 Service Temporarily Unavailable` (or 502, depending on the
controller's state). The app is healthy, the Service is healthy,
and the Ingress is wrong.

```bash
kubectl -n demo describe ingress crashloop-app
kubectl -n ingress-nginx logs -l app.kubernetes.io/component=controller --tail=20
```

The controller's log shows the backend lookup failing. Fix: re-apply
`manifests/ingress.yaml`, then `curl http://app.local/` works again.

## Expected output

- `kubectl -n demo get endpoints crashloop-app`: two pod IPs.
- `nslookup crashloop-app` from a debug pod; the Service
  ClusterIP.
- `curl http://app.local/`: the app JSON, greeting "Hello from
  a ConfigMap!".
- `curl http://app.local/health`: `{"status": "ok"}`.

## How to tell you're done

- [ ] The Service has two endpoints, and you can say what an
      Endpoints object is.
- [ ] DNS resolution works from inside the cluster for both the
      short name and the fully qualified name.
- [ ] `curl http://app.local/` works through the Ingress.
- [ ] Fault 1: empty Endpoints, and you found it with `kubectl
      get endpoints`.
- [ ] Fault 2: connection refused with endpoints present, and
      you found it by comparing targetPort with containerPort.
- [ ] Fault 3: a 503 from nginx with a healthy app, and you found
      it in the Ingress backend name.
- [ ] `bash ../../tools/check-app.sh`; all four checks PASS.

## Watch out for

- **An Ingress without a controller is a wish, not a route.**
  The object applies fine and does nothing. If `curl
  http://app.local/` fails and the Ingress looks right, check the
  controller first: `kubectl -n ingress-nginx get pods`.
- **`ingressClassName` matters.** An Ingress with no class, or
  the wrong class, is ignored by the controller. `kubectl get
  ingress` shows the class in the CLASS column; an empty CLASS
  means no controller claimed it.
- **`/etc/hosts` is per-machine.** `app.local` resolves on your
  laptop because you added it there. A pod in the cluster does
  not know that name: inside the cluster, use the Service DNS
  name instead.
- **A Service's ClusterIP is only reachable inside the cluster.**
  Curling it from your laptop fails. That is why Lab 01 used
  port-forward and this lab uses Ingress.
- **The LoadBalancer Service of the ingress controller never
  gets an external IP on kind.** That is normal (Lab 00). The
  controller is reachable through the hostPort mapping, not
  through that Service.
