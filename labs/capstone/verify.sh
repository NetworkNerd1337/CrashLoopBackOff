#!/usr/bin/env bash
# verify.sh — the capstone's final check. Run it from this directory:
#   bash verify.sh
#
# It checks the whole stack, in the order a user would notice it:
# the pods are Running and Ready, the Service has endpoints, the
# PVC is Bound, the Ingress has an address, the app answers through
# the Ingress, and the visit counter still counts. All six must
# PASS. If any fails, go back to the incident — something is still
# broken.
set -u

PASS=0
FAIL=0

ok() {
  echo "PASS  $1"
  PASS=$((PASS + 1))
}

bad() {
  echo "FAIL  $1"
  FAIL=$((FAIL + 1))
}

# 1. The pods are Running and Ready.
READY=$(kubectl -n demo get deployment crashloop-app -o jsonpath='{.status.readyReplicas}' 2>/dev/null || echo 0)
DESIRED=$(kubectl -n demo get deployment crashloop-app -o jsonpath='{.spec.replicas}' 2>/dev/null || echo 0)
if [ -n "$READY" ] && [ -n "$DESIRED" ] && [ "$READY" = "$DESIRED" ] && [ "$READY" != "0" ]; then
  ok "Deployment crashloop-app: $READY/$DESIRED replicas ready"
else
  bad "Deployment crashloop-app: ${READY:-0}/${DESIRED:-0} replicas ready"
fi

# 2. The Service has endpoints.
ENDPOINTS=$(kubectl -n demo get endpoints crashloop-app -o jsonpath='{.subsets[*].addresses[*].ip}' 2>/dev/null)
if [ -n "$ENDPOINTS" ]; then
  ok "Service crashloop-app has endpoints ($ENDPOINTS)"
else
  bad "Service crashloop-app has endpoints"
fi

# 3. The PVC is Bound.
PVC_STATUS=$(kubectl -n demo get pvc app-data -o jsonpath='{.status.phase}' 2>/dev/null || echo "missing")
if [ "$PVC_STATUS" = "Bound" ]; then
  ok "PVC app-data is Bound"
else
  bad "PVC app-data is Bound (status: $PVC_STATUS)"
fi

# 4. The Ingress exists and the controller gave it an address.
INGRESS_ADDR=$(kubectl -n demo get ingress crashloop-app -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null)
if [ -n "$INGRESS_ADDR" ]; then
  ok "Ingress crashloop-app has address $INGRESS_ADDR"
else
  bad "Ingress crashloop-app has an address"
fi

# 5. The app answers through the Ingress.
if [ -n "$INGRESS_ADDR" ]; then
  BODY=$(curl -fsS -H "Host: app.local" "http://$INGRESS_ADDR/" 2>/dev/null || true)
  if echo "$BODY" | grep -q '"app": *"crashloop-app"'; then
    ok "GET http://app.local/ returns the app JSON"
  else
    bad "GET http://app.local/ returns the app JSON (got: ${BODY:-nothing})"
  fi
else
  bad "GET http://app.local/ returns the app JSON (no Ingress address)"
fi

# 6. The visit counter still counts — data survived the incident.
if [ -n "$INGRESS_ADDR" ]; then
  VISITS=$(curl -fsS -H "Host: app.local" "http://$INGRESS_ADDR/visits" 2>/dev/null | grep -o '"visits": *[0-9]*' | grep -o '[0-9]*' || true)
  if [ -n "$VISITS" ]; then
    ok "GET /visits returns a counter (now $VISITS)"
  else
    bad "GET /visits returns a counter"
  fi
else
  bad "GET /visits returns a counter (no Ingress address)"
fi

echo
echo "$PASS passed, $FAIL failed."
if [ "$FAIL" -gt 0 ]; then
  echo "Something is still broken — re-read the incident report template and keep diagnosing."
  exit 1
fi
echo "All checks passed — the incident is over. Now write it up."
