#!/usr/bin/env bash
# check-env.sh — verify the machine before Lab 00 starts.
#
# Ten checks. All ten must PASS before you create the cluster.
# Run it from this directory:  bash check-env.sh
#
# It checks the tools, not the cluster: if the cluster already
# exists, it still passes — the cluster checks live in Lab 00.

set -u

PASS=0
FAIL=0

check() {
  local name="$1"
  shift
  if "$@" >/dev/null 2>&1; then
    echo "PASS  $name"
    PASS=$((PASS + 1))
  else
    echo "FAIL  $name"
    FAIL=$((FAIL + 1))
  fi
}

check "docker is installed" command -v docker
check "docker daemon is running" docker info
check "kind is installed" command -v kind
check "kubectl is installed" command -v kubectl
check "curl is installed" command -v curl
check "git is installed" command -v git

# kind 0.33.0 or newer, kubectl within one minor version of the
# cluster (1.37). The cluster is 1.37, so kubectl 1.36, 1.37 or
# 1.38 is acceptable.
if kind version 2>/dev/null | grep -Eq 'v0\.(3[3-9]|[4-9][0-9])'; then
  echo "PASS  kind is v0.33.0 or newer ($(kind version | head -1))"
  PASS=$((PASS + 1))
else
  echo "FAIL  kind is v0.33.0 or newer (found: $(kind version 2>/dev/null | head -1))"
  FAIL=$((FAIL + 1))
fi

if kubectl version --client -o json 2>/dev/null | grep -Eq '"minor": "(36|37|38)"'; then
  echo "PASS  kubectl is v1.36, v1.37 or v1.38 ($(kubectl version --client 2>/dev/null | head -1))"
  PASS=$((PASS + 1))
else
  echo "FAIL  kubectl is v1.36, v1.37 or v1.38 (found: $(kubectl version --client 2>/dev/null | head -1))"
  FAIL=$((FAIL + 1))
fi

# 8 GB of RAM is the recommended floor: one control-plane node and
# two workers, plus the ingress controller and the demo app. The
# threshold is 7.5 GB in bytes, because an "8 GB" laptop usually
# reports a little under 8 GiB of usable memory.
TOTAL_MEM_BYTES=$(free -b 2>/dev/null | awk '/^Mem:/ {print $2}')
if [ -z "$TOTAL_MEM_BYTES" ]; then
  # macOS: sysctl reports bytes.
  TOTAL_MEM_BYTES=$(sysctl -n hw.memsize 2>/dev/null)
fi
if [ -n "$TOTAL_MEM_BYTES" ] && [ "$TOTAL_MEM_BYTES" -ge 7500000000 ]; then
  echo "PASS  at least 8 GB of RAM ($((TOTAL_MEM_BYTES / 1000000000)) GB found)"
  PASS=$((PASS + 1))
else
  echo "FAIL  at least 8 GB of RAM (${TOTAL_MEM_BYTES:-unknown} bytes found)"
  FAIL=$((FAIL + 1))
fi

# 20 GB of free disk for the kind node images, the app image, and
# the cluster's volumes. GNU df and BSD df spell the options
# differently; try both.
FREE_GB=""
if df -BG . >/dev/null 2>&1; then
  FREE_GB=$(df -BG . | awk 'NR==2 {gsub(/G/, "", $4); print $4}')
elif df -g . >/dev/null 2>&1; then
  FREE_GB=$(df -g . | awk 'NR==2 {print $4}')
fi
if [ -n "$FREE_GB" ] && [ "$FREE_GB" -ge 20 ]; then
  echo "PASS  at least 20 GB of free disk (${FREE_GB} GB free)"
  PASS=$((PASS + 1))
else
  echo "FAIL  at least 20 GB of free disk (${FREE_GB:-unknown} GB free)"
  FAIL=$((FAIL + 1))
fi

echo
echo "$PASS passed, $FAIL failed."
if [ "$FAIL" -gt 0 ]; then
  echo "Fix the failures above, then run this script again."
  exit 1
fi
echo "All checks passed — you can create the cluster."
