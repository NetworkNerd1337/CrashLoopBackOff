# kubectl cheat-sheet

The commands this repo uses most, in the order you reach for them.
All examples assume the `demo` namespace. Add `-n demo` to every
command, or set the namespace once:

```bash
kubectl config set-context --current --namespace=demo
```

## Seeing things

```bash
kubectl get pods                        # status, restarts, age
kubectl get pods -o wide                # + node and pod IP
kubectl get deployments                 # desired vs ready replicas
kubectl get services                    # ClusterIP, ports
kubectl get endpoints crashloop-app     # which pods the Service sees
kubectl get ingress                     # hosts, address, class
kubectl get pvc                         # claims and their phase
kubectl get pv                          # volumes and their phase
kubectl get nodes                       # the cluster itself
kubectl get storageclass                # what storage is available
kubectl get events --sort-by=.lastTimestamp   # recent history, newest last
```

## Reading one thing closely

```bash
kubectl describe pod <name>             # events, last state, exit code
kubectl describe deployment crashloop-app
kubectl describe service crashloop-app
kubectl describe pvc app-data
kubectl describe ingress crashloop-app
kubectl get pod <name> -o yaml          # the whole object, as stored
```

## Logs

```bash
kubectl logs <pod>                      # current container
kubectl logs <pod> --previous           # the dead container — the one that matters
kubectl logs -l app=crashloop-app --tail=20   # by label, last 20 lines
kubectl logs -f <pod>                   # follow live
kubectl logs <pod> --since=5m           # last five minutes only
```

## Inside a pod

```bash
kubectl exec -it <pod> -- sh            # a shell in the container
kubectl exec <pod> -- env | grep APP_   # one command, no shell
```

## Changing things

```bash
kubectl apply -f manifests/             # create or update from files
kubectl scale deployment/crashloop-app --replicas=4
kubectl rollout status deployment/crashloop-app
kubectl rollout restart deployment/crashloop-app
kubectl rollout undo deployment/crashloop-app
kubectl delete pod <name>               # the Deployment makes a new one
kubectl delete -f manifests/            # remove everything in a file
```

## Resources

```bash
kubectl top pods                        # CPU and memory in use
kubectl top nodes
```

(`kubectl top` needs metrics-server — Lab 06 installs it.)

## Cluster lifecycle (kind)

```bash
kind create cluster --name crashloop --config labs/00-setup/kind-config.yaml
kind get clusters
kubectl cluster-info
kind delete cluster --name crashloop
kind load docker-image crashloop-app:1.0.0 --name crashloop
```

## Port-forwarding (debugging only)

```bash
kubectl port-forward service/crashloop-app 8080:80
kubectl port-forward pod/<name> 8080:5000
```

## The diagnostic loop (Lab 02)

1. `kubectl get pods` — what is the status?
2. `kubectl describe pod <name>` — what happened? Read Events and Last State.
3. `kubectl logs <name> --previous` — what did the dead container say?
4. `kubectl get events --sort-by=.lastTimestamp` — what else happened?
5. Check the wiring — Endpoints, selectors, Ingress backend, PVC, ConfigMap keys.
6. `kubectl top pod` — is it a resource problem?
7. `kubectl exec` — look inside, last resort.
