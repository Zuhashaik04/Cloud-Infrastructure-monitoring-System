# Cloud Infrastructure Monitoring and Automated Incident Detection Using AWS, Prometheus, Grafana and Linux

A complete, industry-standard, beginner-friendly observability, automated alerting, and incident-response project built for **Ubuntu Linux on AWS EC2** using **Prometheus**, **Node Exporter**, **Alertmanager**, **Grafana**, **Docker Compose**, and **Bash automation**—tailored for aspiring **Cloud Support Engineers**, **DevOps Engineers**, and **SREs**.

---

## Table of Contents

- [1. Project Overview](#1-project-overview)
- [2. Problem Statement](#2-problem-statement)
- [3. Objectives](#3-objectives)
- [4. Technologies Used](#4-technologies-used)
- [5. Architecture Explanation](#5-architecture-explanation)
- [6. Key Features](#6-key-features)
- [7. Repository Structure](#7-repository-structure)
- [8. Prerequisites](#8-prerequisites)
- [9. Installation & Local Quick Start](#9-installation--local-quick-start)
- [10. AWS EC2 Deployment Instructions](#10-aws-ec2-deployment-instructions)
- [11. Dashboard & UI Access](#11-dashboard--ui-access)
- [12. Incident Simulation & Runbooks](#12-incident-simulation--runbooks)
- [13. Troubleshooting](#13-troubleshooting)
- [14. Project Results & Preview Images](#14-project-results--preview-images)
- [15. Project Walkthrough](#15-project-walkthrough)
- [16. Future Improvements](#16-future-improvements)
- [17. Learning Outcomes](#17-learning-outcomes)
- [18. License](#18-license)

---

## 1. Project Overview

Modern cloud environments require continuous visibility into compute, memory, storage, network, and service availability. This project implements a containerized monitoring and automated incident-detection stack deployed on an **Ubuntu Linux** host (local VM/WSL2 or **AWS EC2**) that collects live OS metrics, visualizes trends in **Grafana**, evaluates alert rules in **Prometheus**, routes grouped notifications via **Alertmanager**, and accelerates root cause analysis through **Bash diagnostic scripts** and **incident runbooks**.

---

## 2. Problem Statement

Without centralized monitoring and automated alerting, Linux infrastructure issues—such as sudden CPU saturation, memory leaks leading to OOM kills, disk exhaustion (`ENOSPC`), or silent exporter/network outages—often go unnoticed until end users experience downtime. Cloud Support teams need:
1. Real-time metrics and historical trend visibility.
2. Proactive, low-noise threshold alerting before outages escalate.
3. Standardized CLI diagnostics, troubleshooting guides, and Root Cause Analysis (RCA) workflows.

---

## 3. Objectives

- Continuously monitor **CPU utilization**, **RAM utilization**, **disk utilization**, **network traffic (RX/TX)**, **server uptime**, **CPU load average**, and **Node Exporter availability**.
- Automate alert detection for 5 real-world failure scenarios (`HighCPUUsage`, `HighMemoryUsage`, `HighDiskUsage`, `NodeExporterDown`, `ServerMonitoringFailure`).
- Provision Grafana datasources and dashboards automatically via Infrastructure-as-Code.
- Provide safe, repeatable Bash automation scripts for installation, stack lifecycle, health checks, and incident report generation.
- Document end-to-end AWS EC2 setup, security hardening, troubleshooting, and interview readiness.

---

## 4. Technologies Used

| Technology | Selected Version | Role in Project |
| :--- | :--- | :--- |
| **AWS EC2** | Ubuntu Server 22.04 / 24.04 LTS | Cloud virtual machine hosting the monitored Linux OS and Docker stack |
| **Ubuntu Linux** | 22.04 / 24.04 LTS | Target server operating system |
| **Docker & Docker Compose** | Docker Engine + Compose v2 | Containerized deployment, internal networking, and persistent volumes |
| **Prometheus** | `prom/prometheus:v2.53.3` | Metrics scraping (`15s`), TSDB storage (`15d` retention), alert rule evaluation |
| **Node Exporter** | `prom/node-exporter:v1.8.2` | Linux kernel & hardware metric exporter (`/proc`, `/sys`, `/`) |
| **Alertmanager** | `prom/alertmanager:v0.27.0` | Alert grouping, inhibition, repeat intervals, and optional email routing |
| **Grafana** | `grafana/grafana:11.2.2` | Auto-provisioned real-time monitoring dashboards |
| **Bash** | GNU Bash | Automation, health checks, threshold warnings, and incident report generation |
| **Git & GitHub** | Git | Version control and documentation |

---

## 5. Architecture Explanation

The stack runs four services inside an isolated Docker bridge network (`monitoring-net`) with persistent named volumes:

- **Node Exporter (`:9100`)** reads host `/proc`, `/sys`, and `/` read-only and exposes system telemetry at `/metrics`.
- **Prometheus (`:9090`)** scrapes `node-exporter:9100` and `localhost:9090` every 15 seconds and evaluates [alerts.yml](prometheus/alerts.yml).
- **Alertmanager (`:9093`)** receives firing alerts, groups them by `alertname`, `severity`, and `instance`, inhibits child alerts when `ServerMonitoringFailure` fires, and works out-of-the-box without external SMTP credentials (with an optional `.env` + `envsubst` email template).
- **Grafana (`:3000`)** connects to Prometheus via [datasource.yml](grafana/provisioning/datasources/datasource.yml) and auto-loads [server-monitoring.json](grafana/dashboards/server-monitoring.json).

See [docs/architecture.md](docs/architecture.md) and [diagrams/architecture-diagram.mmd](diagrams/architecture-diagram.mmd) for full details.

---

## 6. Key Features

- **Zero-Touch Grafana Provisioning**: Datasource and 10-panel dashboard load automatically on first boot.
- **5 Validated Prometheus Alert Rules**: Sustained duration (`for: 1m–3m`) prevents transient false positives.
- **Credential-Free Default Startup + Secure Email Template**: Runs immediately without SMTP secrets; supports secure `envsubst` email setup.
- **8 Defensive Bash Scripts**: Dependency validation, non-destructive diagnostics, color-coded warnings, and timestamped Markdown incident reports.
- **5 Safe Incident Simulation Runbooks**: Step-by-step triage commands, explanations, root cause, resolution, verification, and prevention.
- **Security-First AWS Guidance**: Least-privilege Security Group rules (`My IP`), SSH tunneling option, and `.gitignore` secret protection.

---

## 7. Repository Structure

```text
cloud-infrastructure-monitoring/
├── README.md
├── LICENSE
├── .gitignore
├── docker-compose.yml
├── .env.example
├── prometheus/
│   ├── prometheus.yml
│   └── alerts.yml
├── alertmanager/
│   ├── alertmanager.yml
│   └── alertmanager.email.yml.template
├── grafana/
│   ├── provisioning/
│   │   ├── datasources/
│   │   │   └── datasource.yml
│   │   └── dashboards/
│   │       └── dashboard.yml
│   └── dashboards/
│       └── server-monitoring.json
├── scripts/
│   ├── install_dependencies.sh
│   ├── start_monitoring.sh
│   ├── stop_monitoring.sh
│   ├── check_server_health.sh
│   ├── check_disk_usage.sh
│   ├── check_memory_usage.sh
│   ├── check_cpu_usage.sh
│   └── generate_incident_report.sh
├── incidents/
│   ├── incident-01-high-cpu.md
│   ├── incident-02-high-memory.md
│   ├── incident-03-high-disk.md
│   ├── incident-04-node-exporter-down.md
│   └── incident-05-server-unavailable.md
├── docs/
│   ├── architecture.md
│   ├── installation-guide.md
│   ├── aws-ec2-setup.md
│   ├── prometheus-configuration.md
│   ├── grafana-configuration.md
│   ├── alert-configuration.md
│   ├── troubleshooting-guide.md
│   ├── root-cause-analysis.md
│   └── project-explanation.md
├── screenshots/
│   ├── README.md
│   ├── 01-architecture-overview.png
│   ├── 02-expected-grafana-dashboard.png
│   ├── 03-expected-prometheus-alerts.png
│   └── 04-expected-cli-health-report.png
└── diagrams/
    └── architecture-diagram.mmd
```

---

## 8. Prerequisites

- Ubuntu 22.04 LTS or 24.04 LTS (local VM, WSL2, or AWS EC2 instance)
- Minimum 1 vCPU, 1 GB RAM (2 GB RAM recommended for stress testing), 10 GB free disk
- `sudo` privileges to install Docker Engine and Docker Compose v2
- Ports `3000`, `9090`, `9093`, and `9100` available locally

---

## 9. Installation & Local Quick Start

```bash
# 1. Enter the project directory
cd cloud-infrastructure-monitoring

# 2. Make all Bash scripts executable
chmod +x scripts/*.sh

# 3. Install Docker Engine, Docker Compose plugin, and utilities (Ubuntu)
./scripts/install_dependencies.sh
newgrp docker

# 4. Create your environment file and update GRAFANA_ADMIN_PASSWORD
cp .env.example .env
nano .env

# 5. Start the entire monitoring stack
./scripts/start_monitoring.sh

# 6. Verify containers and run local server health check
docker compose ps
./scripts/check_server_health.sh
```

To stop the stack safely without deleting persisted metrics/dashboards:
```bash
./scripts/stop_monitoring.sh
```

---

## 10. AWS EC2 Deployment Instructions

Full beginner-friendly instructions—including AWS account setup, EC2 Ubuntu instance launch, instance sizing, `.pem` key pairs, **restricted Security Groups**, SSH port forwarding, and cost termination—are documented in [docs/aws-ec2-setup.md](docs/aws-ec2-setup.md).

**Security Reminders**:
- Restrict SSH (`22`) and monitoring UIs (`3000`, `9090`, `9093`) to **My IP (`/32`)** or keep monitoring ports closed and use an **SSH tunnel** (`ssh -L 3000:localhost:3000 ...`).
- Do **not** expose Node Exporter (`9100`) to the public internet.
- Never commit `.env` or `.pem` files to GitHub.

---

## 11. Dashboard & UI Access

| Service | URL (Local / SSH Tunnel) | Default Credentials / Notes |
| :--- | :--- | :--- |
| **Grafana** | `http://localhost:3000` | Configured in `.env` (`GRAFANA_ADMIN_USER` / `GRAFANA_ADMIN_PASSWORD`) |
| **Prometheus** | `http://localhost:9090` | Check **Status → Targets** and **Alerts** |
| **Alertmanager** | `http://localhost:9093` | View grouped active/silenced alerts |
| **Node Exporter** | `http://localhost:9100/metrics` | Raw Prometheus exposition metrics |

In Grafana, open **Dashboards → Infrastructure Monitoring → AWS EC2 Linux Server Monitoring Dashboard** (`refresh: 10s`, default range `Last 1 hour`).

---

## 12. Incident Simulation & Runbooks

Practice real-world Cloud Support Engineer diagnostics safely in your test environment using the five structured runbooks:

1. [Incident 01: High CPU Utilization (`INC-001`)](incidents/incident-01-high-cpu.md)
2. [Incident 02: High Memory Utilization (`INC-002`)](incidents/incident-02-high-memory.md)
3. [Incident 03: High Disk Utilization (`INC-003`)](incidents/incident-03-high-disk.md)
4. [Incident 04: Node Exporter Service Failure (`INC-004`)](incidents/incident-04-node-exporter-down.md)
5. [Incident 05: Server or Monitoring Target Unavailable (`INC-005`)](incidents/incident-05-server-unavailable.md)

During any incident, generate a point-in-time system snapshot report with:
```bash
./scripts/generate_incident_report.sh
```

---

## 13. Troubleshooting

See [docs/troubleshooting-guide.md](docs/troubleshooting-guide.md) for **Problem → Possible Cause → Investigation Command → Solution → Verification** playbooks covering Docker failures, target `DOWN` states, Grafana provisioning, alert firing delays, port bindings, and AWS Security Group timeouts.

---

## 14. Project Results & Preview Images

> **Note**: The images below are **illustrative preview mockups** illustrating the architecture and expected UI/CLI outputs based on the repository configurations. Replace them with real captures after deploying the stack on your Ubuntu host or AWS EC2 instance. See [screenshots/README.md](screenshots/README.md) for details.

### Architecture Overview
![Architecture Overview](screenshots/01-architecture-overview.png)

### Expected Grafana Monitoring Dashboard
![Expected Grafana Dashboard](screenshots/02-expected-grafana-dashboard.png)

### Expected Prometheus Targets & Alert Rules
![Expected Prometheus Targets and Alerts](screenshots/03-expected-prometheus-alerts.png)

### Expected CLI Health Check & Incident Report Output
![Expected CLI Health Check Output](screenshots/04-expected-cli-health-report.png)

---

## 15. Project Walkthrough

- **[Project Explanation & Walkthrough](docs/project-explanation.md)**: Structured architecture walkthrough, safe incident simulation guide, root cause analysis workflow, and key takeaways.

---

## 16. Future Improvements

- Add **AWS EC2 Service Discovery (`ec2_sd_configs`)** to automatically monitor fleets of EC2 instances.
- Integrate **Prometheus + Loki + Promtail** for centralized log aggregation alongside metrics.
- Automate EC2 infrastructure provisioning with **Terraform** and configuration management with **Ansible**.
- Add **TLS / Reverse Proxy (Nginx or Caddy)** in front of Grafana and Prometheus for HTTPS access.

---

## 17. Learning Outcomes

- Hands-on understanding of Linux resource telemetry (`/proc`, `/sys`, CPU states, `MemAvailable`, inodes, and open file descriptors).
- Practical experience writing PromQL expressions, threshold alerts, inhibition rules, and auto-provisioned Grafana dashboards.
- Production-minded Docker Compose orchestration and AWS EC2 Security Group hardening.
- Structured Cloud Support incident triage, verification, and blameless Root Cause Analysis (RCA).

---

## 18. License

Licensed under the [MIT License](LICENSE).
