# Root Cause Analysis (RCA) Methodology

## 1. What Is Root Cause Analysis in Cloud Support?
Root Cause Analysis (RCA) is a structured post-incident investigation process used by Cloud Support and SRE teams to identify the **underlying systemic cause** of an outage—not just its immediate symptom—and define actionable preventive controls so the incident does not recur.

## 2. Standard 5-Phase Incident Lifecycle

```text
1. Detection & Triage   ──▶ Alert fires in Prometheus/Alertmanager or user reports issue
2. Containment          ──▶ Stabilize service & stop blast radius (e.g., stop runaway process)
3. Deep Investigation   ──▶ Inspect logs, metrics, kernel messages, network & dependencies
4. Resolution & Verify  ──▶ Apply permanent fix and confirm metrics/alerts return to normal
5. Postmortem (RCA)     ──▶ Document timeline, 5-Whys root cause, and preventive action items
```

## 3. The "5 Whys" Example (High Disk Incident)
- **Symptom**: Prometheus stopped writing metrics and Grafana dashboards froze.
- **Why 1?** Why did Prometheus stop writing metrics? → Because `/var/lib/docker/volumes` ran out of disk space (`ENOSPC`).
- **Why 2?** Why did the disk reach 100% capacity? → Because uncompressed application/container JSON logs grew to 18 GB.
- **Why 3?** Why did container logs grow without bound? → Because Docker's default `json-file` logging driver had no `max-size` or `max-file` rotation limit.
- **Why 4?** Why wasn't this caught before hitting 100%? → Because disk alerting was either missing or ignored when `HighDiskUsage` fired at 85%.
- **Root Cause**: Missing Docker log rotation policy combined with unactioned disk capacity alerts.
- **Corrective Actions**: Configure `log-opts` (`max-size: 10m`, `max-file: 3`) in `/etc/docker/daemon.json`, enable `HighDiskUsage` alert routing, and resize/prune test volumes.

## 4. Generating Evidence Automatically
Use the included automation script during any active incident to capture point-in-time CPU, RAM, disk, top processes, and container states into `reports/`:
```bash
./scripts/generate_incident_report.sh
```
Combine that report with the five incident runbooks in [incidents/](../incidents/) to write complete, blameless postmortems.
