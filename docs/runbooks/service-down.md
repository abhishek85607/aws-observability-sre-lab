# Runbook: APiServiceDown 

- **Serverity:** Critical
- **Condition:** `up{job="api-service"} == 0` for 30s

# Quick Checks
1. Check container state: `docker ps -a | grep api-service`
2. Inspect last logs: `docker logs --tail 50 api-service`

# Mitigation
- Restart container: `docker compose up -d api-service`