# Lab 02: CrashLoopBackOff

Break the app in the five classic ways, and learn the diagnostic loop that fixes all of them.

This lab is why the repo has its name. `CrashLoopBackOff` is the status you'll see more than any other in a Kubernetes career, and it's never the diagnosis. It's the symptom. The diagnosis is always one command away, and this lab shows you which one.

Budget about an hour, starting from Lab 01 with a healthy app you can break. Novice level.

## Ideas to hold onto

- **The diagnostic loop, in order:** `kubectl get pods` (what is the status?) → `kubectl describe pod` (what happened? read Events and Last State) → `kubectl logs` (what did the app say?) → `kubectl logs --previous` (what did the *dead* container say?) → `kubectl get events` (what else happened?).
- **The five faults, one cause each:** a tag that does not exist (ImagePullBackOff, no logs; the container never started); a command that exits immediately (exit code 1); a missing environment variable (KeyError in the logs); memory over the limit (OOMKilled, exit code 137, clean logs); a liveness probe on a path that does not exist (restarts with clean logs. Kubernetes killing a healthy container).
- **Four of the five faults share a status.** `CrashLoopBackOff` tells you the container keeps dying; it never tells you why. The logs do.
- **The restart delay grows.** After a crash the kubelet waits 10 seconds, then 20, then 40, doubling up to 5 minutes. That wait is the "BackOff". Do not wait it out; the evidence is available immediately.

```mermaid
flowchart LR
    classDef code fill:#1A1A1A,stroke:#4ADE80,stroke-width:2px,color:#E5E5E5
    classDef gate fill:#1A1A1A,stroke:#C9A86A,stroke-width:2px,color:#E5E5E5
    classDef live fill:#0F2A4A,stroke:#38BDF8,stroke-width:2px,color:#E5E5E5
    classDef you fill:#14532D,stroke:#22C55E,stroke-width:2px,color:#E5E5E5
    GET[kubectl get pods: the status]:::live --> DESC[kubectl describe (Events, exit code]:::gate
    DESC --> LOGS[kubectl logs --previous) the dead container]:::code
    LOGS --> FIX[Fix the manifest, apply, prove it]:::you
```

## Checkpoints

- For each of the five faults, you can say what the status was, what `describe` showed, and what the logs (or the absence of logs) proved.
- You used `kubectl logs --previous` at least once and can say why it matters.
- You can explain the difference between `ImagePullBackOff` and `CrashLoopBackOff`, and what `OOMKilled` and exit code 137 mean.
- The app is healthy again: `bash ../../tools/check-app.sh` passes all four checks.

## Where people trip

- **Two faults can look identical.** Faults 2, 3, 4, and 5 all show `CrashLoopBackOff`. Never diagnose from the status column alone.
- **`kubectl logs` without `--previous` shows the current container only.** If it just started, the output is empty; that does not mean there is nothing to see.
- **A pod in CrashLoopBackOff still has a name you can use.** `kubectl logs` and `kubectl describe` work on a pod in any state.

Full steps: [labs/02-crash-loop-backoff/README.md](https://github.com/NetworkNerd1337/CrashLoopBackOff/blob/main/labs/02-crash-loop-backoff/README.md)

**Next:** [Lab 03: ConfigMaps and Secrets](Lab-03-ConfigMaps-and-Secrets)
