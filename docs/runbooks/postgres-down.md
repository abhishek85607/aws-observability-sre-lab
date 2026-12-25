# Runbook: PostgresDown 

- **Serverity:** Critical
- **Condition:** `pg_up == 0` for 30s

# Quick Checks
1. Check container state: `docker ps -a | grep postgres`
2. Check disk space: `df -h`

# mitigation
- Start/restart DB: `docker compose up -d postgres`
