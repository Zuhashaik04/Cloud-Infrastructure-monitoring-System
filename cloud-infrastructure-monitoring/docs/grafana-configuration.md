# Grafana Configuration & Dashboard Guide

## 1. Automatic Provisioning
Grafana is configured via Infrastructure-as-Code provisioning files so both the Prometheus datasource and the server monitoring dashboard load automatically on first startup—no manual UI import needed.

- **Datasource Provisioning**: [datasource.yml](../grafana/provisioning/datasources/datasource.yml)
  - Sets `uid: prometheus`, `url: http://prometheus:9090`, `access: proxy`, and `isDefault: true`.
- **Dashboard Provisioning**: [dashboard.yml](../grafana/provisioning/dashboards/dashboard.yml)
  - Watches `/var/lib/grafana/dashboards` (mounted from `./grafana/dashboards`) and places dashboards into the **Infrastructure Monitoring** folder.
- **Dashboard JSON**: [server-monitoring.json](../grafana/dashboards/server-monitoring.json)
  - Title: **AWS EC2 Linux Server Monitoring Dashboard**
  - Default Time Range: `Last 1 hour` (`now-1h` to `now`)
  - Auto-Refresh: `10s`

## 2. Included Dashboard Panels

| Panel Title | Visualization | Thresholds |
| :--- | :--- | :--- |
| **Node Exporter Availability** | Stat (`UP` / `DOWN`) | `0` = Red (`DOWN`), `1` = Green (`UP`) |
| **Server Uptime** | Stat (Duration) | Blue/Green |
| **CPU Usage (%)** | Gauge | `<80%` Green, `80–90%` Yellow, `>90%` Red |
| **Memory Usage (%)** | Gauge | `<85%` Green, `85–95%` Yellow, `>95%` Red |
| **Disk Usage (%)** | Gauge | `<85%` Green, `85–90%` Yellow, `>90%` Red |
| **CPU Utilization Over Time** | Time Series | Threshold line at `80%` |
| **Memory Utilization Over Time** | Time Series | Threshold line at `85%` |
| **CPU Load Average** | Time Series (`1m`, `5m`, `15m`) | Continuous trend |
| **Network Received Bytes (RX)** | Time Series (`Bps`) | Inbound throughput excluding `lo` |
| **Network Transmitted Bytes (TX)** | Time Series (`Bps`) | Outbound throughput excluding `lo` |

## 3. Verifying Grafana Provisioning
1. Log in at `http://localhost:3000` (credentials from `.env`).
2. Navigate to **Connections → Data sources → Prometheus** and click **Save & test**.
3. Navigate to **Dashboards → Infrastructure Monitoring → AWS EC2 Linux Server Monitoring Dashboard**.
4. Confirm panels populate within 15–30 seconds (two Prometheus scrape intervals).
