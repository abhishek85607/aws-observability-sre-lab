# Runbook: HighLatencyP99
- **Severity:** Warning
- **SLO Targets:** p99 `< 500ms` over 5m

# Quick Checks
1. Check `api:http_latency_p99:5m` in Prometheus.
2. Review slow request logs in Loki (`duration_ms > 500`).
3. Check CPU/RAM presure via cAdisor panel.

# Mitigation
- Identity slow route (e.g., `/slow`) or DB lock.
- Scale resources or optimize slow queries.
