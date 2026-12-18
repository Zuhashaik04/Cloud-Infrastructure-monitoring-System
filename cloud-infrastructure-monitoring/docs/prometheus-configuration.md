# Prometheus Configuration Guide

## 1. Configuration Files
- [prometheus.yml](../prometheus/prometheus.yml): Global scrape intervals, external labels, Alertmanager endpoint, rule files, and scrape jobs.
- [alerts.yml](../prometheus/alerts.yml): PromQL alerting rules and severity/annotation metadata.

## 2. Scrape Jobs Explained
In `prometheus/prometheus.yml`:
1. **`prometheus` job (`localhost:9090`)**: Monitors Prometheus itself (TSDB health, scrape duration, rule evaluation latency).
2. **`node-exporter` job (`node-exporter:9100`)**: Collects OS-level metrics from the Ubuntu server every `15s` via the internal Docker DNS hostname `node-exporter`.

## 3. Core PromQL Queries Used

| Metric | PromQL Expression | Purpose |
| :--- | :--- | :--- |
| **Target Up/Down** | `up{job="node-exporter"}` | Returns `1` if scrape succeeded, `0` if failed. |
| **CPU Usage (%)** | `100 - (avg by (instance) (rate(node_cpu_seconds_total{mode="idle"}[2m])) * 100)` | Subtracts average idle CPU percentage over 2 minutes from 100%. |
| **Memory Usage (%)** | `(1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) * 100` | Calculates used RAM using `MemAvailable` (excludes reclaimable page cache). |
| **Disk Usage (%)** | `(1 - (node_filesystem_avail_bytes{mountpoint="/",fstype!="tmpfs"} / node_filesystem_size_bytes{mountpoint="/",fstype!="tmpfs"})) * 100` | Percentage of root filesystem capacity consumed. |
| **Network RX (B/s)** | `rate(node_network_receive_bytes_total{device!="lo"}[5m])` | Inbound network throughput per interface. |
| **Network TX (B/s)** | `rate(node_network_transmit_bytes_total{device!="lo"}[5m])` | Outbound network throughput per interface. |
| **Uptime (seconds)** | `time() - node_boot_time_seconds` | Elapsed time since last system boot. |
| **Load Average** | `node_load1`, `node_load5`, `node_load15` | 1m, 5m, and 15m Linux scheduler load averages. |

## 4. Validating Configuration Changes
If you edit `prometheus.yml` or `alerts.yml`, validate syntax inside the Prometheus container using `promtool`:
```bash
docker exec monitoring-prometheus promtool check config /etc/prometheus/prometheus.yml
docker exec monitoring-prometheus promtool check rules /etc/prometheus/alerts.yml
```

To reload configuration without restarting the container (`--web.enable-lifecycle` is enabled):
```bash
curl -X POST http://localhost:9090/-/reload
```
