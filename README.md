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