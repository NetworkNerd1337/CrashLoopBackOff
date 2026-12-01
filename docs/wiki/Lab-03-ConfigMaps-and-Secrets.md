# Lab 03 — ConfigMaps and Secrets

Move the app's configuration out of the image and into Kubernetes objects — and learn what happens when the wiring is wrong.

| Time | Level | You need first |
| --- | --- | --- |
| About 45 minutes | Novice | Lab 02 — the app is healthy again |

## Purpose

Hardcoding configuration into a container image means rebuilding the image to change a greeting. Kubernetes has two objects for configuration — ConfigMaps for ordinary settings, Secrets for sensitive ones — and this lab wires both into the app, then breaks the wiring three ways.

## Concepts

- **A ConfigMap is a bag of key-value pairs.** Pods read it as environment variables (each key becomes a variable) or as files (each key becomes a file in a mounted directory). Change the ConfigMap, and the data changes — but a pod that already read it as environment variables keeps the old values until it restarts. Mounted files update live (the kubelet re-syncs them, usually within a minute). Two ways to read the same object, two update behaviours.
- **A Secret is the same shape, base64-encoded, and treated as sensitive.** It is not encryption — anyone who can read the Secret can decode it. The lab's Secret holds a demo value; real credentials belong in a real secrets manager.
- **The app reads configuration from three places, in priority order:** a file (`/config/APP_GREETING`, from the ConfigMap volume) wins; the environment (`APP_GREETING`, from `envFrom`) is the fallback; neither means the app crashes at startup (Lab 02, fault 3). `/info` reports which source won — and never prints the secret value.
- **The three faults:** a misspelled ConfigMap key (`CreateContainerConfigError`, the event names the missing key); a Secret that does not exist (same status, different cause — the event names the missing object); a ConfigMap mounted in the wrong place (healthy pods, wrong behaviour — only `/info` reveals it).

```mermaid
flowchart LR
    classDef code fill:#1A1A1A,stroke:#4ADE80,stroke-width:2px,color:#E5E5E5
    classDef gate fill:#1A1A1A,stroke:#C9A86A,stroke-width:2px,color:#E5E5E5
    classDef live fill:#0F2A4A,stroke:#38BDF8,stroke-width:2px,color:#E5E5E5
    CM[ConfigMap app-config]:::code --> ENV[envFrom — environment variables]:::live
    CM --> VOL[Volume mount — files in /config]:::live
    SEC[Secret app-secret]:::gate --> ENV
    ENV --> APP[crashloop-app]:::code
    VOL --> APP
```

## Checkpoints

- The app serves the ConfigMap greeting and `/info` reports `greeting_source: configmap`.
- You changed the greeting in the ConfigMap, saw that the pods did *not* pick it up, and restarted the rollout to apply it.
- You can explain why a ConfigMap volume mount updates live but an environment variable does not.
- Faults 1 and 2 both showed `CreateContainerConfigError`, and you can say which object each one was missing.
- Fault 3 showed healthy pods with the wrong behaviour, and you found it through `/info`, not through `kubectl get pods`.
- `bash ../../tools/check-app.sh` — all four checks PASS.

## Gotchas

- **ConfigMaps and Secrets are namespaced.** `app-config` in `demo` is invisible to a pod in `default`.
- **A Secret is base64, not encrypted.** Do not put real credentials in a manifest, and do not paste Secret output into an issue.
- **Updating a ConfigMap does not restart your pods.** `kubectl rollout restart` is the manual step.

Full steps: [labs/03-configmaps-and-secrets/README.md](https://github.com/NetworkNerd1337/CrashLoopBackOff/blob/main/labs/03-configmaps-and-secrets/README.md)

**Next:** [Lab 04 — Services and Ingress](Lab-04-Services-and-Ingress)
