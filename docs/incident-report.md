# Incident Report: Simulated API 5xx Spike & DB Outage

- **Date:** YYYY-MM-DD
- **Duration:** ~X minutes
- **Severity:** Critical
- **Detected By:** Prometheus Alert (`HighErrorRate5xx` / `Postgresdown`)


## TimeLine
| Time (UTC) | Event |
| :--- | :--- |
| `HH:MM` | Injected failure using `chaos/inject-failures.sh` / `k6` |
| `HH:MM` | Alert transitioned to `PENDING` -> `FIRING` |
| `HH:MM` | Root cause identified via Loki logs in Grafana |
| `HH:MM` | Recovery command executed |
| `HH:MM` | Alert resolved, SLO restored |

## Root Cause
*(Describe what logs in Loki showed, e.g., `db_connection_failed` or `simulated_failure_triggered`.)*

## Resolution
*(Exact command/fix applied to restore service.)*

## Action Items
- Add automated restart policies / readiness checks.
- Tune alert `for:` duration if noisy.