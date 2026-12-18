# Project Explanation & Interview Walkthrough Guide

Use this structured guide to explain the **Cloud Infrastructure Monitoring and Automated Incident Detection** project clearly in Cloud Support, DevOps, or SRE interviews.

> **Honesty & Accuracy Note**: In interviews, always distinguish clearly between what you **built and configured** in the codebase versus what you **personally executed and observed** in a live AWS EC2 or local Docker environment. Do not claim to have run live tests unless you have actually executed them yourself.

---

## 1. How to Introduce This Project in an Interview (60-Second Pitch)
> "I built an end-to-end Cloud Infrastructure Monitoring and Automated Incident Detection project targeting an Ubuntu Linux server on AWS EC2. Using Docker Compose, I integrated Node Exporter to collect OS-level telemetry, Prometheus to scrape metrics every 15 seconds and evaluate five threshold-based alert rules, Alertmanager to group and route alerts, and Grafana with auto-provisioned dashboards for real-time visualization. To support real-world Cloud Support workflows, I also wrote Bash diagnostic scripts for CPU, memory, disk, and incident report generation, alongside five incident runbooks and troubleshooting playbooks."

## 2. Why I Selected This Project
Entry-level Cloud Support Engineers spend their day diagnosing server slowdowns, disk-full outages, service crashes, and connectivity issues. Instead of only learning commands in isolation, I wanted a practical project that ties together **AWS EC2 networking/security**, **Linux internals (`/proc`, `/sys`, `df`, `free`, `ps`, `ss`)**, **container orchestration (Docker Compose)**, **observability (Prometheus + Grafana)**, and **structured incident response**.

## 3. Architecture Explanation
1. **Collection Layer**: `monitoring-node-exporter` (`prom/node-exporter:v1.8.2`) mounts host `/proc`, `/sys`, and `/` read-only and exposes metrics on port `9100`.
2. **Storage & Alert Evaluation Layer**: `monitoring-prometheus` (`prom/prometheus:v2.53.3`) scrapes `node-exporter:9100` and `localhost:9090` every 15 seconds over the `monitoring-net` bridge network, stores TSDB data in a persistent volume (`15d` retention), and evaluates `prometheus/alerts.yml`.
3. **Alert Routing Layer**: `monitoring-alertmanager` (`prom/alertmanager:v0.27.0`) receives firing alerts on port `9093`, groups them by `alertname`, `severity`, and `instance`, inhibits duplicate child alerts, and supports optional SMTP notifications via environment variables.
4. **Visualization Layer**: `monitoring-grafana` (`grafana/grafana:11.2.2`) auto-provisions the Prometheus datasource and loads `server-monitoring.json` on startup at port `3000`.
5. **Automation Layer**: Bash scripts in `scripts/` handle installation, stack start/stop, threshold checks, and Markdown incident report generation.

## 4. My Responsibilities in This Project
- Designing the Docker Compose multi-container architecture with persistent volumes, restart policies, and internal networking.
- Writing valid PromQL queries and 5 alerting rules (`HighCPUUsage`, `HighMemoryUsage`, `HighDiskUsage`, `NodeExporterDown`, `ServerMonitoringFailure`).
- Building an auto-provisioned 10-panel Grafana dashboard covering CPU, RAM, disk, network RX/TX, uptime, load average, and target availability.
- Authoring 8 defensive Bash scripts (`set -euo pipefail`, dependency checks, non-destructive diagnostics).
- Writing AWS EC2 deployment instructions with least-privilege security practices (My IP Security Groups, SSH tunneling, no hardcoded secrets).
- Creating 5 safe incident simulation guides and a structured troubleshooting + RCA framework.

## 5. How Monitoring Works (End-to-End Flow)
1. Node Exporter exposes raw counters and gauges from Linux `/proc` and `/sys` at `/metrics`.
2. Prometheus scrapes `/metrics` every `15s` and stores timestamped samples.
3. Grafana queries Prometheus via PromQL every `10s` to render gauges, status indicators, and time-series graphs.
4. In parallel, Prometheus evaluates `alerts.yml` every `15s`. When a rule stays true for its `for` duration (`1m`–`3m`), Prometheus sends an alert payload to Alertmanager.

## 6. How Incidents Are Designed to Be Simulated Safely
Each incident document in `incidents/` defines a bounded, non-destructive test method designed strictly for lab/test environments:
- **INC-001 (High CPU)**: Bounded `stress-ng --cpu` with `--timeout 180s` to trigger `HighCPUUsage` (>80% for 2m).
- **INC-002 (High Memory)**: `stress-ng --vm` allocating ~88% of RAM with `--timeout 180s` to trigger `HighMemoryUsage` (>85% for 2m).
- **INC-003 (High Disk)**: Creating a temporary file with `fallocate` sized to cross 85% without hitting 100%, then removing it (`rm -f`).
- **INC-004 (Node Exporter Down)**: `docker compose stop node-exporter` to trigger `NodeExporterDown` (`up == 0` for 1m).
- **INC-005 (Server/Target Unavailable)**: `docker network disconnect monitoring-net monitoring-node-exporter` for 3+ minutes to simulate network isolation and trigger `ServerMonitoringFailure`.

## 7. How Root Causes Are Identified
Instead of guessing from a single symptom, the workflow correlates three sources:
1. **Metrics (Grafana & Prometheus)**: Pinpoints *when* the spike or drop started and which resource saturated first.
2. **CLI Diagnostics (`scripts/` + Linux tools)**: Identifies *which* process (`ps`), filesystem (`df -hT`, `df -i`, `du`), kernel event (`dmesg -T`), or socket (`ss -tulnp`) caused it.
3. **Container & System Logs**: `docker logs` and `journalctl` reveal application errors or restarts.

## 8. How Incidents Are Resolved
- **Compute spikes**: Graceful `SIGTERM` (`kill -15`) or container restart/resource limits, verified via `check_cpu_usage.sh` / `check_memory_usage.sh`.
- **Disk exhaustion**: Removing temporary files, vacuuming old journals (`journalctl --vacuum-time=7d`), pruning unused Docker build cache, and verifying via `check_disk_usage.sh`.
- **Target/network outages**: Reconnecting Docker networks, restarting crashed exporters, or fixing AWS Security Group rules, then confirming `up == 1` in Prometheus Targets.

## 9. Challenges Addressed in the Design
- **Containerized Host Visibility**: Ensuring `node-exporter` sees the Ubuntu host's actual CPU, RAM, and root disk rather than just container-local stats by mounting `/proc`, `/sys`, and `/` read-only with `--path.*` flags.
- **Credential-Free Startup vs. Email Alerting**: Ensuring Alertmanager starts cleanly out-of-the-box without real SMTP credentials while still documenting secure `envsubst` + `.env` email configuration.
- **Accurate Linux Memory Calculation**: Using `MemAvailable` instead of `MemFree` in both PromQL and `check_memory_usage.sh` so Linux page cache does not trigger false memory alerts.
- **Consistent Datasource Linking**: Explicit `uid: prometheus` in `datasource.yml` so the provisioned JSON dashboard connects automatically on first boot.

## 10. What I Learned
- How Linux exposes hardware and process state through `/proc` and `/sys`.
- Why PromQL `rate()` is necessary for monotonic counters like `node_cpu_seconds_total` and `node_network_*_bytes_total`.
- How Prometheus `for` clauses and Alertmanager `inhibit_rules` prevent alert fatigue.
- Why securing monitoring ports (restricted Security Groups / SSH tunneling) and avoiding hardcoded credentials are essential on AWS.

## 11. Possible Follow-Up Interview Questions
1. *"What happens if the EC2 instance reboots—do your containers and Prometheus metrics survive?"*
   → Yes: `restart: unless-stopped` restarts all four containers, and named Docker volumes (`monitoring_prometheus_data`, `monitoring_grafana_data`, `monitoring_alertmanager_data`) persist data across restarts.
2. *"Why did you separate `NodeExporterDown` (1m) and `ServerMonitoringFailure` (3m)?"*
   → A 1-minute failure flags an exporter service outage quickly, while a 3-minute persistent outage escalates to a server/network availability failure and uses Alertmanager inhibition to suppress duplicate child alerts.
3. *"How would you monitor multiple EC2 instances instead of just one?"*
   → Run Node Exporter on each target instance, host Prometheus/Grafana centrally, and configure Prometheus `ec2_sd_configs` with an IAM read-only role and Security Group rules allowing TCP `9100` only from the Prometheus server.
