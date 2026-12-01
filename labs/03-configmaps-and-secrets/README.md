# Lab 03 — ConfigMaps and Secrets

Move the app's configuration out of the image and into Kubernetes
objects — and learn what happens when the wiring is wrong.

> **Purpose:** hardcoding configuration into a container image
> means rebuilding the image to change a greeting. Kubernetes has
> two objects for configuration — ConfigMaps for ordinary settings,
> Secrets for sensitive ones — and this lab wires both into the
> app, then breaks the wiring three ways.

| Time | Level | You need first |
| --- | --- | --- |
| About 45 minutes | Novice | Lab 02 — the app is healthy again |

## ConfigMaps and Secrets, in one paragraph each

**A ConfigMap** is a bag of key-value pairs stored in the API
server. Pods read it two ways: as environment variables (each
key becomes a variable) or as files (each key becomes a file in a
mounted directory). Change the ConfigMap, and the data changes —
but a pod that already read it as environment variables keeps the
old values until it restarts. Files mounted from a ConfigMap do
update live (the kubelet re-syncs them, usually within a minute),
which is a real difference worth knowing.

**A Secret** is the same shape with two differences: the values
are stored base64-encoded, and Kubernetes treats them as
sensitive — they are not shown in `kubectl get` output, and they
are only sent to nodes that run pods using them. A Secret is not
encryption (anyone who can read the Secret can decode it), and
this lab's Secret holds a demo value. Real credentials belong in
a real secrets manager, not in a manifest you commit — but the
mechanics are the same, and the mechanics are what this lab
teaches.

The app reads configuration from three places, in priority order:

1. **A file** — `/config/APP_GREETING`, mounted from the
   ConfigMap. If the file exists, it wins. `/info` reports
   `greeting_source: configmap`.
2. **The environment** — `APP_GREETING`, loaded from the same
   ConfigMap via `envFrom`. The fallback. `/info` reports
   `greeting_source: environment`.
3. **Nowhere** — if neither exists, the app crashes at startup
   (Lab 02, fault 3). Configuration is required, not optional.

## Steps

### 1. Apply the ConfigMap, the Secret, and the new Deployment

From this directory:

```bash
kubectl apply -f manifests/
kubectl -n demo rollout status deployment/crashloop-app
```

The Deployment now uses `envFrom` to load every key from
`app-config` and `app-secret` as environment variables, and
mounts the ConfigMap at `/config`.

### 2. Check what the app sees

```bash
bash ../../tools/check-app.sh
kubectl -n demo port-forward service/crashloop-app 8080:80 &
curl http://localhost:8080/info
```

Expect (example):

```json
{"api_key_set": true, "app": "crashloop-app", "data_dir": "/data", "greeting_source": "configmap", "pod": "crashloop-app-...", "version": "1.0.0"}
```

`greeting_source` is `configmap` — the file won. And `curl
http://localhost:8080/` shows the greeting "Hello from a
ConfigMap!". Note what `/info` does *not* show: the API key
value. It reports only that a key is set. That is how a secret
should behave everywhere — present, never printed.

### 3. Change the greeting without rebuilding anything

Edit `manifests/configmap.yaml`: change the `APP_GREETING` value
to something of your own, then:

```bash
kubectl apply -f manifests/configmap.yaml
```

Now wait — and watch what does *not* happen. The pods keep
serving the old greeting, because they read the ConfigMap as
environment variables at startup, and environment variables do
not change while a process runs. Restart the pods:

```bash
kubectl -n demo rollout restart deployment/crashloop-app
kubectl -n demo rollout status deployment/crashloop-app
```

Curl `/` again: the new greeting appears. Now check the file:
the mounted file updated on its own within about a minute (the
kubelet syncs ConfigMap volumes), but the environment variable
did not — which is why the restart was needed. Two ways to read
the same object, two update behaviours. Remember this; it is the
most common ConfigMap surprise in real clusters.

Change the greeting back to "Hello from a ConfigMap!" and
restart again, so the later labs see what they expect.

### 4. Fault 1 — the ConfigMap key name is wrong

```bash
kubectl apply -f broken/wrong-key.yaml
kubectl -n demo get pods
```

Status: `CreateContainerConfigError`. The Deployment asks for a
ConfigMap key called `GREETING`, but the key is `APP_GREETING`.
Kubernetes refuses to start the container at all — there is no
container to crash, so there are no logs either. `describe` names
the missing key:

```bash
kubectl -n demo describe pod <name>
```

The Events say: `Couldn't find key GREETING in ConfigMap
demo/app-config`. Fix it by re-applying the healthy Deployment:

```bash
kubectl apply -f manifests/deployment.yaml
```

### 5. Fault 2 — the Secret does not exist

```bash
kubectl apply -f broken/missing-secret.yaml
kubectl -n demo get pods
```

Status: `CreateContainerConfigError` again — same status, different
cause. This time the Deployment references a Secret called
`app-secret-missing`, which does not exist. `describe` names it:

```bash
kubectl -n demo describe pod <name>
```

The Events say: `secret "app-secret-missing" not found`. Fix it
the same way: re-apply `manifests/deployment.yaml`.

### 6. Fault 3 — the ConfigMap is mounted in the wrong place

```bash
kubectl apply -f broken/wrong-mount.yaml
kubectl -n demo get pods
```

Status: `Running`, 1/1 Ready, 0 restarts. Everything looks fine.
It is not. The ConfigMap is mounted at `/etc/app-config`, but the
app reads `/config/APP_GREETING` — so the file is never found and
the app falls back to the environment variable. The greeting is
still "Hello from a ConfigMap!" (the environment variable has the
same value), so even the output looks right. The only tell is
`/info`:

```bash
kubectl -n demo port-forward service/crashloop-app 8080:80 &
curl http://localhost:8080/info
```

`greeting_source` is `environment`, not `configmap`. The app
works, but it is not reading what you think it is reading. Fix it
by re-applying `manifests/deployment.yaml`, then confirm
`greeting_source` is `configmap` again.

## Expected output

- `kubectl -n demo get pods` — 2 pods, `1/1 Running`, `0`
  restarts.
- `curl http://localhost:8080/` — greeting "Hello from a
  ConfigMap!".
- `curl http://localhost:8080/info` — `greeting_source:
  "configmap"`, `api_key_set: true`, and no secret value anywhere
  in the output.

## Check your work

- [ ] The app serves the ConfigMap greeting and `/info` reports
      `greeting_source: configmap`.
- [ ] You changed the greeting in the ConfigMap, saw that the
      pods did *not* pick it up, and restarted the rollout to
      apply it.
- [ ] You can explain why a ConfigMap volume mount updates live
      but an environment variable does not.
- [ ] Faults 1 and 2 both showed `CreateContainerConfigError`,
      and you can say which object each one was missing.
- [ ] Fault 3 showed healthy pods with the wrong behaviour, and
      you found it through `/info`, not through `kubectl get pods`.
- [ ] `bash ../../tools/check-app.sh` — all four checks PASS.

## Gotchas

- **ConfigMaps and Secrets are namespaced.** `app-config` in
  `demo` is invisible to a pod in `default`. A "not found" error
  can mean the object is in the wrong namespace, not that it does
  not exist.
- **A Secret is base64, not encrypted.** `kubectl -n demo get
  secret app-secret -o yaml` shows the encoded value, and anyone
  who can read the Secret can decode it with one command. Do not
  put real credentials in a manifest, and do not paste Secret
  output into an issue.
- **`stringData` is a convenience, not a different kind of
  Secret.** The API server converts it to base64 `data:` on
  write. Reading the Secret back always shows `data:`.
- **Updating a ConfigMap does not restart your pods.** Nothing
  watches the ConfigMap and restarts the Deployment for you.
  `kubectl rollout restart` is the manual step, and in real
  systems people automate it (or hash the ConfigMap into the pod
  template so a change triggers a rollout).
