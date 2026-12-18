# System Architecture

## 1. Overview
The **Cloud Infrastructure Monitoring and Automated Incident Detection** platform implements a pull-based observability and automated alerting pipeline on an **AWS EC2 Ubuntu Linux** server using **Docker Compose**.

## 2. Technology Stack & Pinned Versions

| Component | Version / Image | Purpose | Default Port |
| :--- | :--- | :--- | :--- |
| **Host OS** | Ubuntu 22.04 / 24.04 LTS | Cloud server operating system on AWS EC2 | 22 (SSH) |
| **Container Runtime** | Docker Engine + Compose v2 | Container orchestration & lifecycle management | — |
| **Node Exporter** | `prom/node-exporter:v1.8.2` | Collects Linux kernel, CPU, RAM, disk, and network metrics | `9100` |
| **Prometheus** | `prom/prometheus:v2.53.3` | Scrapes metrics every 15s, stores TSDB, evaluates alert rules | `9090` |
| **Alertmanager** | `prom/alertmanager:v0.27.0` | Deduplicates, groups, inhibits, and routes firing alerts | `9093` |
| **Grafana** | `grafana/grafana:11.2.2` | Auto-provisioned visualization dashboards | `3000` |

## 3. Architecture Diagram
See [architecture-diagram.mmd](../diagrams/architecture-diagram.mmd) for the Mermaid source.

```mermaid
flowchart TB
    Host["AWS EC2 Ubuntu Server (/proc, /sys, /rootfs)"] -->|"Read-only mounts"| NE["Node Exporter (:9100)"]
    NE -->|"HTTP GET /metrics (15s)"| PROM["Prometheus (:9090)"]
    PROM -->|"Evaluates alerts.yml (15s)"| AM["Alertmanager (:9093)"]
    PROM -->|"PromQL Queries"| GRAF["Grafana (:3000)"]
```

## 4. Data Flow Step-by-Step
1. **Metric Exposure (Node Exporter)**:
   `monitoring-node-exporter` mounts the host's `/proc`, `/sys`, and `/` read-only (`/host/proc`, `/host/sys`, `/rootfs`) and exposes real host metrics at `http://node-exporter:9100/metrics`.
   *(Note: Because `node-exporter` runs on the `monitoring-net` bridge network with port `9100:9100` mapped, host CPU, memory, disk, and uptime metrics reflect the EC2 host directly, while container network counters reflect the bridge interface unless `network_mode: host` is used.)*
2. **Metric Scraping & Storage (Prometheus)**:
   `monitoring-prometheus` scrapes `localhost:9090` (self-monitoring) and `node-exporter:9100` every **15 seconds**, storing time-series data in the persistent Docker volume `monitoring_prometheus_data` with a 15-day default retention window.
3. **Rule Evaluation & Alert Firing**:
   Every 15 seconds, Prometheus evaluates `prometheus/alerts.yml`. If a threshold condition (e.g., CPU > 80% for 2m) holds continuously for its `for` duration, Prometheus transitions the alert from `Pending` to `Firing` and sends it to `alertmanager:9093`.
4. **Alert Grouping & Routing (Alertmanager)**:
   `monitoring-alertmanager` groups related alerts by `alertname`, `severity`, and `instance`, applies inhibition rules (suppressing `NodeExporterDown` when `ServerMonitoringFailure` is active), and surfaces alerts in `:9093` (or optional SMTP email).
5. **Visualization (Grafana)**:
   `monitoring-grafana` automatically provisions the Prometheus datasource (`grafana/provisioning/datasources/datasource.yml`) and loads `AWS EC2 Linux Server Monitoring Dashboard` (`grafana/dashboards/server-monitoring.json`) on startup.
6. **CLI Diagnostics (Bash Scripts)**:
   When an alert fires or SSH access is needed, engineers run `scripts/check_*.sh` and `scripts/generate_incident_report.sh` directly on the Ubuntu host to inspect live processes, memory, disk partitions, and container state.
