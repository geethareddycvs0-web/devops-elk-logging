#!/bin/bash
set -euo pipefail
echo "🗑️  Removing ELK Stack..."
kubectl delete namespace logging sample-apps --ignore-not-found
kubectl delete clusterrole filebeat --ignore-not-found
kubectl delete clusterrolebinding filebeat --ignore-not-found
echo "✅ All resources removed"
echo "  To stop Minikube: minikube stop"
