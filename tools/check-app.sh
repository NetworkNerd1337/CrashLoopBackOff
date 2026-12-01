#!/usr/bin/env bash
# check-app.sh — is the demo app actually working, end to end?
#
# Port-forwards the Service to localhost:8080 and curls the four
# endpoints that matter: / (the app), /health (liveness),
# /ready (readiness), and /visits (persistence). Each check prints
# PASS or FAIL. Exit code 0 means the app is healthy.
#
# Usage:  bash tools/check-app.sh [namespace] [service]
# Defaults: namespace demo, service crashloop-app.
#
# This is the script the capstone's verify.sh calls. It needs a
# running cluster and a deployed app — it cannot run without them,
# so CI does not run it. It is a lab tool, not a test.

set -u

NAMESPACE="${1:-demo}"
SERVICE="${2:-crashloop-app}"
PORT_FORWARD_PORT=8080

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

# The Service must exist and have endpoints, or there is nothing
# to forward to.
if ! kubectl -n "$NAMESPACE" get service "$SERVICE" >/dev/null 2>&1; then
  bad "Service $SERVICE exists in namespace $NAMESPACE"
  echo "$PASS passed, $FAIL failed."
  exit 1
fi
ENDPOINTS=$(kubectl -n "$NAMESPACE" get endpoints "$SERVICE" -o jsonpath='{.subsets[*].addresses[*].ip}' 2>/dev/null)
if [ -z "$ENDPOINTS" ]; then
  bad "Service $SERVICE has endpoints"
else
  ok "Service $SERVICE has endpoints ($ENDPOINTS)"
fi

kubectl -n "$NAMESPACE" port-forward "service/$SERVICE" "$PORT_FORWARD_PORT:80" >/dev/null 2>&1 &
PF_PID=$!
trap 'kill $PF_PID 2>/dev/null || true' EXIT

# Port-forward takes a moment to start listening.
for _ in 1 2 3 4 5 6 7 8 9 10; do
  curl -fsS "http://localhost:$PORT_FORWARD_PORT/health" >/dev/null 2>&1 && break
  sleep 1
done

BODY=$(curl -fsS "http://localhost:$PORT_FORWARD_PORT/" 2>/dev/null || true)
if echo "$BODY" | grep -q '"app": *"crashloop-app"'; then
  ok "GET / returns the app JSON"
else
  bad "GET / returns the app JSON (got: ${BODY:-nothing})"
fi

if curl -fsS "http://localhost:$PORT_FORWARD_PORT/health" 2>/dev/null | grep -q '"status": *"ok"'; then
  ok "GET /health returns ok"
else
  bad "GET /health returns ok"
fi

if curl -fsS "http://localhost:$PORT_FORWARD_PORT/ready" 2>/dev/null | grep -q '"status": *"ready"'; then
  ok "GET /ready returns ready"
else
  bad "GET /ready returns ready"
fi

VISITS=$(curl -fsS "http://localhost:$PORT_FORWARD_PORT/visits" 2>/dev/null | grep -o '"visits": *[0-9]*' | grep -o '[0-9]*' || true)
if [ -n "$VISITS" ]; then
  ok "GET /visits returns a counter (now $VISITS)"
else
  bad "GET /visits returns a counter"
fi

echo
echo "$PASS passed, $FAIL failed."
[ "$FAIL" -eq 0 ]
