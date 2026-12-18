

A cloud infrastructure monitoring and automated incident detection project built using AWS EC2, Ubuntu Linux, Prometheus, Grafana, Alertmanager, Docker Compose, and Bash Scripting.

The project provides real-time infrastructure monitoring, automated alert detection, performance visualization, server health checks, and incident reporting to help identify and troubleshoot infrastructure issues.

-> Overview

Modern cloud infrastructure requires continuous monitoring to maintain system availability, performance, and reliability.

This project implements a centralized monitoring solution for Linux-based cloud infrastructure. It collects system-level metrics, visualizes performance through interactive Grafana dashboards, detects potential infrastructure failures using Prometheus alert rules, and manages notifications through Alertmanager.

Additionally, Bash automation scripts perform system health checks, monitor resource utilization, and generate incident reports to support troubleshooting and root cause analysis.

The monitoring stack can be deployed on an Ubuntu Linux machine, local virtual machine, WSL2, or an AWS EC2 instance.

-> Problem Statement

Cloud infrastructure can experience several performance and availability issues, including:

- High CPU and memory utilization.
- Disk space exhaustion.
- Unexpected server downtime.
- Monitoring service failures.
- Network traffic and performance abnormalities.

Without proper monitoring and automated alerting, these issues may go unnoticed and affect application availability.

This project addresses these challenges by providing real-time monitoring, automated alerts, diagnostic scripts, and structured incident response documentation.

-> Key Features

1. Real-Time Infrastructure Monitoring

- Monitors CPU utilization and load average.
- Tracks RAM and memory utilization.
- Monitors disk space and filesystem usage.
- Tracks incoming and outgoing network traffic.
- Monitors server uptime and availability.

2. Interactive Grafana Dashboards

- Pre-configured Grafana dashboards.
- Real-time infrastructure performance visualization.
- CPU, memory, disk, and network monitoring panels.
- Automatically provisioned Prometheus data source.

3. Automated Alert Detection

- High CPU usage detection.
- High memory usage detection.
- High disk utilization detection.
- Node Exporter availability monitoring.
- Server monitoring failure detection.

4. Alert Management

- Prometheus-based alert rule evaluation.
- Alertmanager integration.
- Alert grouping and inhibition.
- Optional email notification configuration.

5. Bash Automation

- Automated dependency installation.
- Monitoring stack startup and shutdown.
- CPU usage health checks.
- Memory usage health checks.
- Disk utilization checks.
- Server health monitoring.
- Automated incident report generation.

6. Incident Management & Troubleshooting

- Five documented incident scenarios.
- Root cause analysis documentation.
- Troubleshooting procedures.
- Resolution and verification steps.
- Preventive recommendations.

7. AWS Deployment & Security

- AWS EC2 deployment support.
- Ubuntu Server configuration.
- Docker-based service deployment.
- Security Group configuration guidance.
- SSH tunneling for secure dashboard access.



-> Technologies Used

Technology| Purpose
AWS EC2| Cloud infrastructure hosting
Ubuntu Linux| Operating system
Docker| Containerization
Docker Compose| Multi-container orchestration
Prometheus| Metrics collection and monitoring
Node Exporter| Linux system metrics collection
Grafana| Monitoring dashboards and visualization
Alertmanager| Alert grouping and notification management
Bash Scripting| Automation and health checks
Git & GitHub| Version control and project management

Monitoring Stack

- Prometheus: Collects infrastructure metrics every 15 seconds and evaluates alert rules.
- Node Exporter: Exposes Linux system metrics such as CPU, memory, disk, and network statistics.
- Grafana: Displays infrastructure metrics through interactive dashboards.
- Alertmanager: Handles alert grouping, inhibition, and optional email notifications.
- Docker Compose: Deploys and manages the monitoring services together.
- Bash: Automates installation, monitoring operations, diagnostics, and incident reporting.


  -> System Architecture

The monitoring system follows this workflow:

1. Node Exporter collects system-level metrics from the Ubuntu server.
2. Prometheus scrapes metrics from Node Exporter at regular intervals.
3. Prometheus evaluates configured alert rules.
4. Alertmanager receives and manages triggered alerts.
5. Grafana retrieves Prometheus data and displays it through dashboards.
6. Bash scripts perform additional server diagnostics and generate incident reports.

Architecture Diagram

"System Architecture" (screenshots/01-architecture-overview.png)

->Project Structure

cloud-infrastructure-monitoring/
│
├── alertmanager/
│   ├── alertmanager.yml
│   └── alertmanager.email.yml.template
│
├── prometheus/
│   ├── prometheus.yml
│   └── alerts.yml
│
├── grafana/
│   ├── dashboards/
│   │   └── server-monitoring.json
│   └── provisioning/
│       ├── dashboards/
│       └── datasources/
│
├── scripts/
│   ├── install_dependencies.sh
│   ├── start_monitoring.sh
│   ├── stop_monitoring.sh
│   ├── check_cpu_usage.sh
│   ├── check_memory_usage.sh
│   ├── check_disk_usage.sh
│   ├── check_server_health.sh
│   └── generate_incident_report.sh
│
├── incidents/
│   ├── incident-01-high-cpu.md
│   ├── incident-02-high-memory.md
│   ├── incident-03-high-disk.md
│   ├── incident-04-node-exporter-down.md
│   └── incident-05-server-unavailable.md
│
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
│
├── screenshots/
│   ├── 01-architecture-overview.png
│   ├── 02-expected-grafana-dashboard.png
│   ├── 03-expected-prometheus-alerts.png
│   └── 04-expected-cli-health-report.png
│
├── diagrams/
│   └── architecture-diagram.mmd
│
├── docker-compose.yml
├── .env.example
├── .gitignore
├── LICENSE
└── README.md

-> Installation & Setup

Prerequisites

Before starting, ensure you have:

- Ubuntu Linux 22.04 or 24.04 LTS.
- AWS EC2 instance or local Ubuntu environment.
- Minimum 1 vCPU and 1 GB RAM (2 GB RAM recommended).
- At least 10 GB free disk space.
- Sudo privileges.
- Internet connectivity.
- Docker Engine and Docker Compose v2 (installed through the project setup script).

Step 1: Clone the Repository

git clone <YOUR_REPOSITORY_URL>

Navigate to the project directory:

cd cloud-infrastructure-monitoring

Step 2: Give Script Permissions

chmod +x scripts/*.sh

Step 3: Install Dependencies

Run the installation script:

./scripts/install_dependencies.sh

Refresh Docker group membership if required:

newgrp docker

Step 4: Configure Environment Variables

Create your environment configuration file:

cp .env.example .env

Open the configuration file:

nano .env

Update the Grafana administrator password:

GRAFANA_ADMIN_USER=admin
GRAFANA_ADMIN_PASSWORD=your_strong_password

Save the configuration.

Note: Never upload your actual ".env" file or private credentials to GitHub.

Step 5: Start the Monitoring Stack

Run:

./scripts/start_monitoring.sh

This starts the monitoring services using Docker Compose.

Step 6: Verify Running Containers

docker compose ps

Check whether the monitoring services are running.

Step 7: Run Server Health Checks

./scripts/check_server_health.sh

You can also run individual checks:

./scripts/check_cpu_usage.sh
./scripts/check_memory_usage.sh
./scripts/check_disk_usage.sh

Generate an incident report:

./scripts/generate_incident_report.sh

Step 8: Stop the Monitoring Stack

./scripts/stop_monitoring.sh

This stops the containers while preserving the monitoring data volumes.

---

-> Access the Monitoring Dashboards

After successfully starting the monitoring stack, access the following services:

Service| URL| Purpose
Grafana| http://localhost:3000| Infrastructure dashboards
Prometheus| http://localhost:9090| Metrics and alert monitoring
Alertmanager| http://localhost:9093| Alert management
Node Exporter| http://localhost:9100/metrics| Raw system metrics

Grafana Login:

- Username: Configured using "GRAFANA_ADMIN_USER".
- Password: Configured using "GRAFANA_ADMIN_PASSWORD".


-> Project Screenshots

1. System Architecture

"Architecture" (screenshots/01-architecture-overview.png)

2. Grafana Monitoring Dashboard

"Grafana Dashboard" (screenshots/02-expected-grafana-dashboard.png)

3. Prometheus Alerts

"Prometheus Alerts" (screenshots/03-expected-prometheus-alerts.png)

4. Server Health Report

"Health Report" (screenshots/04-expected-cli-health-report.png)

-> Incident Scenarios

The project includes five documented incident scenarios:

Incident| Description
High CPU Usage| Detects excessive CPU utilization
High Memory Usage| Identifies high RAM consumption
High Disk Usage| Detects insufficient disk space
Node Exporter Down| Identifies monitoring exporter failures
Server Unavailable| Detects server monitoring failures

Each incident includes troubleshooting commands, root cause analysis, resolution steps, verification, and preventive measures.


 -> Security Considerations

- Use strong Grafana administrator credentials.
- Restrict AWS Security Group access to trusted IP addresses.
- Avoid exposing monitoring services directly to the public internet.
- Use SSH tunneling for secure remote dashboard access.
- Never expose Node Exporter port "9100" publicly.
- Never commit ".env" files or AWS ".pem" private keys.


