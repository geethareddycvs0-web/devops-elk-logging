.PHONY: help setup teardown status generate-logs docker-build \
       port-forward-kibana port-forward-es logs-es logs-logstash logs-filebeat

help: ## Show all commands
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-25s\033[0m %s\n", $$1, $$2}'

setup: ## One-click deploy full ELK stack
	bash scripts/setup.sh

teardown: ## Remove everything
	bash scripts/teardown.sh

docker-build: ## Build Flask log demo image in Minikube
	eval $$(minikube docker-env) && docker build -t flask-log-demo:latest ./app/

# ── Port Forwarding ──
port-forward-kibana: ## Kibana UI → localhost:5601
	kubectl port-forward svc/kibana 5601:5601 -n logging

port-forward-es: ## Elasticsearch → localhost:9200
	kubectl port-forward svc/elasticsearch 9200:9200 -n logging

# ── Log Generation ──
generate-logs: ## Generate diverse logs (orders, payments, errors, slow requests)
	@echo "📊 Generating logs across Flask app..."
	@MINIKUBE_IP=$$(minikube ip); \
	for i in $$(seq 1 50); do \
		curl -s http://$$MINIKUBE_IP:30050/ > /dev/null; \
		curl -s http://$$MINIKUBE_IP:30050/api/order -X POST > /dev/null; \
		curl -s http://$$MINIKUBE_IP:30050/api/payment -X POST > /dev/null; \
		curl -s http://$$MINIKUBE_IP:30081/ > /dev/null; \
	done
	@echo "Triggering errors and slow requests..."
	@MINIKUBE_IP=$$(minikube ip); \
	for i in $$(seq 1 10); do \
		curl -s http://$$MINIKUBE_IP:30050/api/error > /dev/null; \
		curl -s http://$$MINIKUBE_IP:30050/api/slow > /dev/null; \
	done
	@echo "✅ Logs generated! Check Kibana at http://$$(minikube ip):30561"

# ── Status ──
status: ## Show all pods in logging + sample-apps
	@echo "=== Logging Stack ==="
	kubectl get pods -n logging -o wide
	@echo "\n=== Sample Apps ==="
	kubectl get pods -n sample-apps -o wide
	@echo "\n=== PVCs ==="
	kubectl get pvc -n logging

check-es: ## Check Elasticsearch cluster health
	@curl -s http://$$(minikube ip):30920/_cluster/health?pretty

check-indices: ## List Elasticsearch indices
	@curl -s http://$$(minikube ip):30920/_cat/indices?v

# ── Logs ──
logs-es: ## Tail Elasticsearch logs
	kubectl logs -f statefulset/elasticsearch -n logging

logs-logstash: ## Tail Logstash logs
	kubectl logs -f deployment/logstash -n logging

logs-filebeat: ## Tail Filebeat logs
	kubectl logs -f daemonset/filebeat -n logging

logs-app: ## Tail Flask app logs
	kubectl logs -f deployment/flask-log-demo -n sample-apps
