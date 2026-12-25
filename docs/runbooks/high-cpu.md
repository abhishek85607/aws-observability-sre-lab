# Runbook: HighHostCpu
- **Severity:** Warning
- **Condition:** Host Cpu `> 85` for 2m

## Quick Checks
1. Run `docker stats --no-stream` to identify the noisy container.
2. Check cAdvisor container CPU metrics in Grafana.

## Mitigation
- Stop runaway chaos/load job or increase instance size.
