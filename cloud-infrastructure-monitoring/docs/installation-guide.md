# Installation Guide (Local Linux / WSL2 / Ubuntu VM)

This guide covers setting up and running the monitoring stack on an Ubuntu Linux host (either locally or on AWS EC2). For AWS-specific provisioning steps, see [aws-ec2-setup.md](./aws-ec2-setup.md).

## 1. Prerequisites
- **Operating System**: Ubuntu 22.04 LTS or 24.04 LTS (or WSL2 Ubuntu on Windows).
- **Resources**: Minimum 1 vCPU, 1 GB RAM (2 GB RAM recommended), 10 GB free disk space.
- **Permissions**: `sudo` access to install Docker Engine.
- **Ports Required**: `3000` (Grafana), `9090` (Prometheus), `9093` (Alertmanager), `9100` (Node Exporter).

## 2. Install Dependencies
From the project root (`cloud-infrastructure-monitoring/`):

```bash
chmod +x scripts/*.sh
./scripts/install_dependencies.sh
```

If this is your first time installing Docker, refresh your group membership so you can run `docker` without `sudo`:
```bash
newgrp docker
```

## 3. Configure Environment Variables
Copy `.env.example` to `.env` and set a strong Grafana admin password:

```bash
cp .env.example .env
nano .env
```

Key variables in `.env`:
- `GRAFANA_ADMIN_USER`: Grafana admin username (default `admin`).
- `GRAFANA_ADMIN_PASSWORD`: Change from `change_me_strong_password` to a strong password.
- `BIND_IP`: `0.0.0.0` (for AWS Security Group restricted access) or `127.0.0.1` (for SSH tunnel access).
- `PROMETHEUS_RETENTION_TIME`: Time-series retention period (default `15d`).

## 4. Validate & Start the Stack
```bash
./scripts/start_monitoring.sh
```

This script verifies Docker is running, creates `.env` if absent, runs `docker compose config -q`, and executes `docker compose up -d`.

## 5. Verify Service Health
```bash
docker compose ps
curl -sSf http://localhost:9090/-/healthy && echo "Prometheus OK"
curl -sSf http://localhost:9093/-/healthy && echo "Alertmanager OK"
curl -sSf http://localhost:9100/metrics | head -n 5
curl -sSf http://localhost:3000/api/health && echo "Grafana OK"
```

## 6. Access the Web UIs
- **Grafana**: `http://localhost:3000` (Log in with `GRAFANA_ADMIN_USER` / `GRAFANA_ADMIN_PASSWORD`)
- **Prometheus**: `http://localhost:9090` (Check **Status → Targets** and **Alerts**)
- **Alertmanager**: `http://localhost:9093`
- **Node Exporter Metrics**: `http://localhost:9100/metrics`

## 7. Run CLI Health Checks
```bash
./scripts/check_server_health.sh
./scripts/check_cpu_usage.sh
./scripts/check_memory_usage.sh
./scripts/check_disk_usage.sh
./scripts/generate_incident_report.sh
```

## 8. Stop the Stack Safely
```bash
./scripts/stop_monitoring.sh
```
This stops and removes containers while keeping persistent data volumes (`monitoring_prometheus_data`, `monitoring_grafana_data`, `monitoring_alertmanager_data`) intact.
