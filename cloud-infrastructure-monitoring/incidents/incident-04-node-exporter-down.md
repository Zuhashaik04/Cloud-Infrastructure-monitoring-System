# Incident 04: Node Exporter Service Failure

- **Incident ID**: INC-004
- **Severity**: Critical
- **Affected Component**: Node Exporter Container (`monitoring-node-exporter` on port `9100`)
- **Alert Rule**: `NodeExporterDown` (`prometheus/alerts.yml`)

---

## 1. Problem Description
Prometheus fails to scrape metrics from the Node Exporter target (`node-exporter:9100`) for more than **1 minute**. Because Node Exporter is the telemetry agent exposing CPU, memory, disk, and network metrics, monitoring visibility for the Ubuntu Linux server is lost while Node Exporter is down.

## 2. Symptoms
- Prometheus alert `NodeExporterDown` fires (`up{job="node-exporter"} == 0`).
- Prometheus **Status → Targets** page shows `node-exporter` state as **DOWN** with a connection refused or context deadline exceeded error.
- Grafana `Node Exporter Availability` panel flips from green `UP` to red `DOWN`.
- All time-series panels show flatlines or `No data` starting from the failure timestamp.

## 3. Detection Method
- **Automated Alerting**: Prometheus rule `up{job="node-exporter"} == 0` for `1m`.
- **Dashboard**: Grafana `Node Exporter Availability` stat panel shows `DOWN`.
- **Prometheus Targets UI**: `http://<host>:9090/targets`.

## 4. Safe Simulation Method (Test Environment Only)
Stop only the `node-exporter` container while keeping Prometheus, Alertmanager, and Grafana running:
```bash
docker compose stop node-exporter
```
Wait 60–90 seconds and observe Prometheus Targets (`http://localhost:9090/targets`) and Alerts (`http://localhost:9090/alerts`).

## 5. Investigation Commands & Rationale

| Command | Why It Is Used |
| :--- | :--- |
| `docker compose ps` | Checks whether `monitoring-node-exporter` is `Exited`, `Restarting`, or missing. |
| `docker logs --tail 50 monitoring-node-exporter` | Displays container stderr/stdout errors (e.g., bad CLI flag, permission error, port conflict). |
| `docker inspect monitoring-node-exporter --format '{{.State.ExitCode}} {{.State.Error}}'` | Reveals the exact exit code and Docker engine error reason. |
| `curl -sSf http://localhost:9100/metrics \| head -n 10` | Tests directly from the host whether Node Exporter is serving HTTP metrics on port `9100`. |
| `ss -tulnp \| grep 9100` | Verifies whether port `9100` is bound or occupied by another conflicting process. |
| `docker network inspect monitoring-net` | Confirms both `monitoring-prometheus` and `monitoring-node-exporter` share the `monitoring-net` Docker bridge network. |

## 6. Root Cause
The `monitoring-node-exporter` container stopped unexpectedly (simulated via `docker compose stop node-exporter`), breaking the HTTP scrape endpoint on port `9100` inside `monitoring-net`.

## 7. Resolution Steps
1. Inspect container logs first to make sure no misconfiguration occurred:
   ```bash
   docker logs --tail 50 monitoring-node-exporter
   ```
2. Restart the `node-exporter` service cleanly:
   ```bash
   docker compose up -d node-exporter
   ```
3. Verify the container stays healthy and is not crash-looping:
   ```bash
   docker compose ps node-exporter
   ```

## 8. Verification Steps
1. Confirm `curl -sSf http://localhost:9100/metrics | head -n 5` returns Prometheus metrics.
2. Open Prometheus **Status → Targets** and verify `node-exporter` state returns to **UP**.
3. Confirm `NodeExporterDown` alert resolves and Grafana `Node Exporter Availability` turns green `UP`.

## 9. Preventive Measures
- Keep `restart: unless-stopped` configured in `docker-compose.yml` for automatic recovery after unexpected crashes or host reboots.
- Avoid exposing port `9100` to `0.0.0.0/0` in AWS Security Groups; keep scraping internal to `monitoring-net` or restricted trusted IPs.
- Test any `docker-compose.yml` flag changes with `docker compose config -q` before restarting services.
