# AWS Observability & SRE Lab (Zero-SSH)

An end-to-end observability and Site Reliability Engineering (SRE) platform deployed on AWS EC2 using **Terraform**, **Ansible**, and **Docker Compose** — operated strictly over **AWS Systems Manager (SSM)** with zero open SSH ports (no port 22, no SSH keys).

This repository documents the full journey from initial provisioning to **real-world debugging, failure resolution, live SLO breaches, and firing alerts**.

---

## Architecture Overview

- **Cloud Provisioning:** Terraform (AWS EC2, IAM Role & Instance Profile for SSM)
- **Configuration Management:** Ansible using the `aws_ssm` connection plugin
- **Applications:**
  - `api-service` — Node.js/Express exposing `/health`, `/db-health`, `/error`, `/slow?ms=...`, and `/metrics`
  - `worker-service` — background polling service
  - `postgres` — PostgreSQL database
- **Observability Stack (11 Containers):**
  - **Metrics:** Prometheus (`v2.54.1`), Node Exporter, cAdvisor, Postgres Exporter
  - **Logging:** Grafana Alloy → Loki (structured JSON logs)
  - **Visualization:** Grafana (auto-provisioned datasource & `sre-overview.json` dashboard)
  - **Alerting:** Prometheus Alertmanager

```text
[ Local Laptop / VS Code ]
         │
         ├── Terraform (Provision EC2 + IAM SSM)
         ├── Ansible over AWS SSM (Zero-SSH Deploy)
         └── SSM Port-Forwarding (3001 Grafana, 9090 Prometheus, 9093 Alertmanager)
                  │
         ┌────────▼──────────────────────────────────────┐
         │              AWS EC2 (obs-host)               │
         │                                               │
         │  api-service ──▶ metrics ──▶ Prometheus       │
         │  worker-service                │  ▲           │
         │  postgres ──▶ exporters ───────┘  │           │
         │                                   ▼           │
         │  container logs ─▶ Alloy ─▶ Loki ─▶ Grafana   │
         │                                   ▲           │
         │  Alertmanager ◀── alert rules ────┘           │
         └───────────────────────────────────────────────┘
```

---

## Repository Structure

```text
aws-observability-sre-lab/
├── ansible/                  # Playbooks, roles (docker, stack), inventory
├── apps/
│   ├── api-service/          # Express API with Prometheus client & JSON logging
│   └── worker-service/       # Background worker
├── chaos/                    # Failure injection & load test scripts
├── db/                       # PostgreSQL init scripts
├── docs/
│   ├── runbooks/             # Alert runbooks (CPU, error rate, latency, DB down)
│   ├── screenshots/          # Dashboard, alerts, targets & terminal screenshots
│   └── incident-report.md    # Incident report template/record
├── observability/
│   ├── alertmanager/         # alertmanager.yml
│   ├── alloy/                # config.alloy (Docker log discovery → Loki)
│   ├── grafana/              # Auto-provisioned datasources & sre-overview.json
│   ├── loki/                 # loki-config.yml
│   └── prometheus/           # prometheus.yml & rules (recording.yml, alerts.yml)
├── terraform/                # EC2, IAM & provider configuration
└── docker-compose.yml        # Full 11-container stack definition
```

---

## SLOs, Recording Rules & Alerting

Defined in `observability/prometheus/rules/recording.yml` and `observability/prometheus/rules/alerts.yml`:

| Metric / Alert | Target / Expression | Purpose |
| :--- | :--- | :--- |
| `api:http_requests:rate5m` | 5m request rate | Tracks API throughput |
| `api:http_requests_5xx:rate5m` | 5m 5xx rate | Tracks server error rate |
| `api:http_error_ratio:rate5m` | SLO `< 1%` (`HighErrorRate5xx`) | Detects error budget burn |
| `api:http_latency_p99:5m` | SLO `< 0.5s` (`HighLatencyP99`) | Detects p99 latency breaches |
| `ApiServiceDown` / `PostgresDown` | Target health | Service availability alerting |
| `HighHostCpu` | Host CPU threshold | Infrastructure saturation |

---

## A-to-Z Failure → Fix Journey (Real Troubleshooting Log)

During deployment and live validation, several real configuration and code bugs were encountered, diagnosed, and resolved:

| # | Failure Observed | Root Cause | Fix Applied |
| :- | :--- | :--- | :--- |
| 1 | Worker & Alloy failed to behave as expected | `INTERVAl_MS` typo in `worker.js` and `discover.` typo in `config.alloy` | Corrected to `INTERVAL_MS` and `discovery.` |
| 2 | Grafana panels failed to query Prometheus | Wrong datasource URL (`.9090`) and plural datasource key in `sre-overview.json` | Fixed URL to `http://prometheus:9090` and singular `datasource` property |
| 3 | Prometheus loaded zero rules | Volume mount typo in `docker-compose.yml`: `/etc/protheus/rules:ro` | Fixed path to `/etc/prometheus/rules:ro` and recreated container |
| 4 | Prometheus entered a crash-loop (`Restarting`) | Template function typo in `alerts.yml`: `humamizePercentage` | Corrected to `humanizePercentage` |
| 5 | `5xx Error Ratio` returned empty vector `[]` | Missing time unit in `recording.yml` range vector: `[5]` | Changed `[5]` to `[5m]` across all recording rules |
| 6 | `p99 Latency` showed `No data` | `http_request_duration_seconds` Histogram in `api-service/server.js` was missing `registers: [register]` | Added `registers: [register]`, rebuilt `api-service` with `--build` |
| 7 | `Live Error Logs` panel showed `No data` | Grafana Loki query used `{container=...}` while Alloy shipped `{containers=...}` | Updated `sre-overview.json` query to `{containers=~".*api-service.*"} |= "error"` |
| 8 | Alerts showed `inactive` when checking later | Traffic spike had aged out of the 5m evaluation window | Ran sustained `/error` and `/slow?ms=1200` load loop to trigger live `firing` state |

---

## Live Validation & Screenshots

### 1. Zero-SSH Deployment — All 11 Containers Running
![Zero-SSH Docker PS](docs/screenshots/docker-ps.png)

### 2. Grafana Overview Dashboard (Live Traffic, SLO Breach & Error Logs)
![Grafana Dashboard](docs/screenshots/grafana-overview.png)

### 3. Prometheus Scrape Targets (All UP)
![Prometheus Targets](docs/screenshots/prometheus-targets.png)

### 4. Prometheus Alert Rules
![Prometheus Alerts](docs/screenshots/prometheus-alerts.png)

### 5. Alertmanager UI
![Alertmanager UI](docs/screenshots/alertmanager.png)

---

## Quick Start (Reproduce Locally on AWS)

### 1. Provision Infrastructure
```bash
cd terraform
terraform init
terraform apply -auto-approve
```

### 2. Deploy the Stack over AWS SSM (Zero-SSH)
```bash
cd ../ansible
ANSIBLE_CONFIG=./ansible.cfg ANSIBLE_ROLES_PATH=./roles ansible-playbook -i inventory/hosts.yml playbooks/deploy.yml
```

### 3. Rebuild `api-service` (if app code changes)
```bash
aws ssm start-session --target <INSTANCE_ID>
cd /opt/obs-sre-lab && sudo docker compose up -d --build api-service
```

### 4. Open Dashboards via SSM Port-Forwarding
Run these in separate local terminal windows:
```powershell
# Grafana -> http://localhost:3001
aws ssm start-session --target <INSTANCE_ID> --document-name AWS-StartPortForwardingSession --parameters '{"portNumber":["3001"],"localPortNumber":["3001"]}'

# Prometheus -> http://localhost:9090
aws ssm start-session --target <INSTANCE_ID> --document-name AWS-StartPortForwardingSession --parameters '{"portNumber":["9090"],"localPortNumber":["9090"]}'

# Alertmanager -> http://localhost:9093
aws ssm start-session --target <INSTANCE_ID> --document-name AWS-StartPortForwardingSession --parameters '{"portNumber":["9093"],"localPortNumber":["9093"]}'
```

### 5. Generate Load & Verify Firing Alerts
```bash
for i in $(seq 1 60); do
  curl -s [http://127.0.0.1:3000/error](http://127.0.0.1:3000/error) > /dev/null
  curl -s "[http://127.0.0.1:3000/slow?ms=1200](http://127.0.0.1:3000/slow?ms=1200)" > /dev/null
  sleep 2
done
```
Check alert states:
```bash
curl -s "[http://127.0.0.1:9090/api/v1/alerts](http://127.0.0.1:9090/api/v1/alerts)" | grep -oE '"alertname":"[^"]+"|"state":"[^"]+"'
```
Expected output:
```text
"alertname":"HighErrorRate5xx"
"state":"firing"
"alertname":"HighLatencyP99"
"state":"firing"
```

---

## Cleanup

Destroy all AWS resources after validation to avoid ongoing charges:
```bash
cd terraform
terraform destroy -auto-approve
```

---

## Author
**Abhishek Kumar** — [GitHub](https://github.com/abhishek85607)