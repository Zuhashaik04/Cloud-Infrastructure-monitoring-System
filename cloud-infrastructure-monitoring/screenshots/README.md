# Project Result & Preview Images

This folder contains visual architecture and expected-result preview images for the monitoring stack.

> **Transparency Note**: The PNG files currently included here are **illustrative visual mockups** generated to show the expected layout of the architecture, Grafana dashboard panels, Prometheus targets/alert rules, and CLI script output. They are **not** captured from a live runtime execution. After deploying the project on Ubuntu or AWS EC2, replace or supplement them with live screenshots from your running environment.

## Included Preview Images

1. **[01-architecture-overview.png](01-architecture-overview.png)** — End-to-end AWS EC2 Ubuntu architecture showing Node Exporter (`:9100`), Prometheus (`:9090`), Alertmanager (`:9093`), Grafana (`:3000`), and Bash scripts.
2. **[02-expected-grafana-dashboard.png](02-expected-grafana-dashboard.png)** — Illustrative preview of the 10-panel auto-provisioned `AWS EC2 Linux Server Monitoring Dashboard`.
3. **[03-expected-prometheus-alerts.png](03-expected-prometheus-alerts.png)** — Illustrative preview of Prometheus scrape targets (`prometheus`, `node-exporter`) and the 5 configured alert rules in `alerts.yml`.
4. **[04-expected-cli-health-report.png](04-expected-cli-health-report.png)** — Illustrative preview of expected terminal output from `check_server_health.sh`, `check_*.sh`, and `generate_incident_report.sh`.

![Architecture Overview](01-architecture-overview.png)
![Expected Grafana Dashboard](02-expected-grafana-dashboard.png)
![Expected Prometheus Targets and Alerts](03-expected-prometheus-alerts.png)
![Expected CLI Health Check Output](04-expected-cli-health-report.png)
