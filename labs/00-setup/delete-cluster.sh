#!/usr/bin/env bash
# delete-cluster.sh — tear the lab cluster down and start clean.
# Run it from this directory:  bash delete-cluster.sh
#
# Deleting the cluster deletes everything in it: the app, the
# volumes, the visit counter. That is the point — a clean slate.
# The cluster is cheap to recreate (Lab 00, step 2).
set -eu
cd "$(dirname "$0")"
kind delete cluster --name crashloop
echo "Cluster 'crashloop' deleted."
