# 📊 DevOps Project 5: ELK Stack Centralized Logging on Kubernetes

[![Elasticsearch](https://img.shields.io/badge/Elasticsearch-8.12-005571?logo=elasticsearch)](https://www.elastic.co/)
[![Logstash](https://img.shields.io/badge/Logstash-8.12-005571?logo=logstash)](https://www.elastic.co/logstash)
[![Kibana](https://img.shields.io/badge/Kibana-8.12-005571?logo=kibana)](https://www.elastic.co/kibana)
[![Filebeat](https://img.shields.io/badge/Filebeat-8.12-005571?logo=beats)](https://www.elastic.co/beats/filebeat)

Set up a **centralized logging infrastructure** using the **ELK stack** (Elasticsearch, Logstash, Kibana) with **Filebeat** on Kubernetes. Collects logs from multiple services, parses structured JSON and plain text, and provides Kibana dashboards for log analysis and debugging.

---

## 📐 Architecture

```
┌──────────────────────────────────────────────────────────────────┐
│                    Kubernetes Cluster (Minikube)                  │
│                                                                   │
│   ┌─────────────────────────────────────────────┐                │
│   │           Namespace: sample-apps             │                │
│   │  ┌─────────────┐     ┌─────────────┐       │                │
│   │  │  Flask App   │     │   Nginx     │       │                │
│   │  │ (JSON logs)  │     │ (access log)│       │                │
│   │  │  :30050      │     │  :30081     │       │                │
│   │  └──────┬───────┘     └──────┬──────┘       │                │
│   └─────────┼────────────────────┼──────────────┘                │
│             │ stdout logs        │                                │
│             ▼                    ▼                                │
│   ┌──────────────────────────────────────────┐                   │
│   │       Filebeat DaemonSet                  │                   │
│   │  (runs on every node, collects all logs)  │                   │
│   │  /var/log/containers/*.log →              │                   │
│   └────────────────┬─────────────────────────┘                   │
│                    │ port 5044                                    │
│                    ▼                                              │
│   ┌──────────────────────────┐                                   │
│   │        Logstash          │                                    │
│   │  • JSON parser           │                                    │
│   │  • Grok patterns         │                                    │
│   │  • K8s metadata          │                                    │
│   │  • Log level extraction  │                                    │
│   └────────────┬─────────────┘                                   │
│                │ port 9200                                        │
│                ▼                                                  │
│   ┌──────────────────────────┐    ┌────────────────────┐         │
│   │     Elasticsearch        │───→│     Kibana         │         │
│   │  (StatefulSet + PVC)     │    │  (Dashboards)      │         │
│   │  Index: app-logs-*       │    │  :30561            │         │
│   │  :30920                  │    └────────────────────┘         │
│   └──────────────────────────┘                                   │
└──────────────────────────────────────────────────────────────────┘
```

## 🗂️ Project Structure

```
devops-project5-elk-logging/
├── app/                              # Log-generating Flask app
│   ├── app.py                        # Structured JSON logging + endpoints
│   ├── requirements.txt
│   └── Dockerfile
├── k8s/
│   ├── namespace/namespace.yaml      # logging + sample-apps namespaces
│   ├── elasticsearch/
│   │   └── elasticsearch.yaml        # StatefulSet + PVC + Services
│   ├── logstash/
│   │   └── logstash.yaml             # Pipeline: beats → parse → ES
│   ├── kibana/
│   │   └── kibana.yaml               # UI for log analysis
│   ├── filebeat/
│   │   └── filebeat.yaml             # DaemonSet + RBAC
│   └── sample-apps/
│       └── apps.yaml                 # Flask + Nginx deployments
├── scripts/
│   ├── setup.sh                      # One-click deploy
│   └── teardown.sh                   # Clean up
├── Makefile
├── .gitignore
└── README.md
```

---

## ⚙️ Tech Stack

| Tool | Purpose |
|------|---------|
| Elasticsearch 8.12 | Log storage, indexing & search |
| Logstash 8.12 | Log processing pipeline (parse, enrich, transform) |
| Kibana 8.12 | Log visualization & dashboards |
| Filebeat 8.12 | Lightweight log collector (DaemonSet) |
| Flask + JSON Logger | App generating structured logs |

---

## 🧠 Key DevOps Concepts Learned

| Concept | Where You Used It |
|---|---|
| **Centralized Logging** | All cluster logs flow to one system |
| **Log Pipeline** | Filebeat → Logstash → Elasticsearch → Kibana |
| **Structured Logging** | JSON format with request IDs, levels, metadata |
| **StatefulSet + PVC** | Persistent Elasticsearch data survives restarts |
| **DaemonSet** | Filebeat runs on every node automatically |
| **Logstash Filters** | JSON parsing, grok patterns, K8s metadata enrichment |
| **Index Lifecycle** | Daily rotating indices (`app-logs-YYYY.MM.dd`) |
| **RBAC** | Filebeat ServiceAccount for K8s API access |
| **Log Levels** | INFO, WARNING, ERROR, EXCEPTION in structured format |
| **K8s Autodiscover** | Filebeat auto-finds new pods to collect from |

---

## 🚀 Quick Start

### Prerequisites
```bash
brew install minikube kubectl docker
```

### One-Click Deploy
```bash
make setup
```

> ⚠️ ELK requires **6GB RAM**. Minikube starts with `--memory=6144`.

### Access

| Service | URL |
|---------|-----|
| Kibana | `http://<minikube-ip>:30561` |
| Elasticsearch | `http://<minikube-ip>:30920` |
| Flask App | `http://<minikube-ip>:30050` |
| Nginx | `http://<minikube-ip>:30081` |

### Generate Logs for Analysis
```bash
make generate-logs   # Sends 200+ requests (orders, payments, errors, slow)
```

### Setting Up Kibana Index Pattern
1. Open Kibana → **Stack Management → Index Patterns**
2. Create pattern: `app-logs-*`
3. Time field: `@timestamp`
4. Go to **Discover** to explore logs!

### Teardown
```bash
make teardown
```

---

## 🔍 Log Types Generated

| Endpoint | Log Level | Type |
|----------|-----------|------|
| `GET /` | INFO | Page view |
| `POST /api/order` | INFO | Order created |
| `POST /api/payment` | INFO/ERROR | Payment success/failure (30% fail rate) |
| `GET /api/error` | ERROR | Deliberate error + exception traceback |
| `GET /api/slow` | WARNING | Slow request (0.5-3s delay) |

---

## ✅ All Make Commands

```bash
make help               # Show all commands
make setup              # Deploy full ELK stack
make teardown           # Remove everything
make generate-logs      # Generate diverse test logs
make status             # Show all pods + PVCs
make check-es           # Elasticsearch cluster health
make check-indices      # List ES indices
make port-forward-kibana  # Kibana → localhost:5601
make port-forward-es    # ES → localhost:9200
make logs-es/logstash/filebeat/app  # Tail component logs
```

---

## 📄 License
MIT License

## 👩‍💻 Author
**Geetha Chinthamreddy**  
Data Engineer → DevOps Engineer
