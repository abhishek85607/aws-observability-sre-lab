# Runbook: HighErrorRate5xx

- **Serverity:** Critical
- **SLO Target:** `< 1%` 5xx responses over 5m

# Quick Checks
1. Inspect error logs in Grafana (Loki): `{container=~".*api-service.*"} |= "error"`
2. Check if DB is reachable: `curl http://127.0.0.1:3000/db-health`
3. Check container restarts: `docker ps -a`

# Mitigation
- If DB errors appear, verify `postgres` container health and restart if needed.
- If caused by `/error` chaos route or bad deploy, stop traffic or roll back image.