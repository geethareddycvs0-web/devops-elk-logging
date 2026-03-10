#!/bin/bash
set -euo pipefail
GREEN='\033[0;32m'; CYAN='\033[0;36m'; YELLOW='\033[1;33m'; NC='\033[0m'
log()  { echo -e "${GREEN}[✓]${NC} $1"; }
info() { echo -e "${CYAN}[→]${NC} $1"; }
warn() { echo -e "${YELLOW}[!]${NC} $1"; }

echo "════════════════════════════════════════════"
echo "  DevOps Project 5: ELK Stack Logging"
echo "════════════════════════════════════════════"

# Check prereqs
for cmd in docker minikube kubectl; do
  command -v $cmd &>/dev/null || { echo "❌ $cmd not found"; exit 1; }
done
log "Prerequisites OK"

# Start Minikube with enough resources for ELK
info "Starting Minikube (4GB RAM needed for ELK)..."
if minikube status 2>/dev/null | grep -q "Running"; then
  log "Minikube already running"
else
  minikube start --cpus=2 --memory=6144 --driver=docker
  log "Minikube started"
fi

# Build Flask app in Minikube
info "Building Flask log demo image..."
eval $(minikube docker-env)
docker build -t flask-log-demo:latest ./app/
log "Image built"

# Deploy namespaces
info "Creating namespaces..."
kubectl apply -f k8s/namespace/namespace.yaml
log "Namespaces created"

# Deploy Elasticsearch
info "Deploying Elasticsearch..."
kubectl apply -f k8s/elasticsearch/elasticsearch.yaml
log "Elasticsearch deployed"

info "Waiting for Elasticsearch to be ready (may take 2-3 min)..."
kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=elasticsearch -n logging --timeout=300s || warn "ES not ready yet, continuing..."
log "Elasticsearch ready"

# Deploy Logstash
info "Deploying Logstash..."
kubectl apply -f k8s/logstash/logstash.yaml
log "Logstash deployed"

# Deploy Kibana
info "Deploying Kibana..."
kubectl apply -f k8s/kibana/kibana.yaml
log "Kibana deployed"

# Deploy Filebeat
info "Deploying Filebeat DaemonSet..."
kubectl apply -f k8s/filebeat/filebeat.yaml
log "Filebeat deployed"

# Deploy sample apps
info "Deploying sample applications..."
kubectl apply -f k8s/sample-apps/apps.yaml
log "Sample apps deployed"

# Wait for all pods
info "Waiting for pods..."
sleep 10
kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=kibana -n logging --timeout=300s || warn "Kibana still starting..."
kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=flask-log-demo -n sample-apps --timeout=120s || warn "Flask app still starting..."

MINIKUBE_IP=$(minikube ip)
echo ""
echo "════════════════════════════════════════════"
echo "  🎉 ELK Stack Deployed!"
echo "════════════════════════════════════════════"
echo ""
echo "  Kibana:         http://${MINIKUBE_IP}:30561"
echo "  Elasticsearch:  http://${MINIKUBE_IP}:30920"
echo "  Flask App:      http://${MINIKUBE_IP}:30050"
echo "  Nginx:          http://${MINIKUBE_IP}:30081"
echo ""
echo "  Generate logs:  make generate-logs"
echo "  Pod status:     make status"
echo ""

info "Pod status:"
kubectl get pods -n logging
kubectl get pods -n sample-apps
