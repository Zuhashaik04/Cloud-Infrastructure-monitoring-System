# Troubleshooting Guide

This guide follows a structured Cloud Support Engineer diagnostic flow (**Problem → Possible Cause → Investigation Command → Solution → Verification**) for common issues in this monitoring stack.

---

## 1. Docker Service Not Starting
- **Problem**: `docker compose up -d` fails with `Cannot connect to the Docker daemon`.
- **Possible Cause**: Docker service is stopped, or the current Linux user is not in the `docker` group.
- **Investigation Command**:
  ```bash
  sudo systemctl status docker
  id -nG "$USER"
  ```
- **Solution**:
  ```bash
  sudo systemctl start docker
  sudo usermod -aG docker "$USER"
  newgrp docker
  ```
- **Verification**: Run `docker info` and confirm server details print without errors.

---

## 2. Docker Compose Errors
- **Problem**: `docker compose up -d` exits with YAML syntax, port conflict, or missing `.env` errors.
- **Possible Cause**: Invalid YAML indentation, missing `.env` file, or host port (`3000`, `9090`, `9093`, `9100`) already bound by another service.
- **Investigation Command**:
  ```bash
  docker compose config -q
  ss -tulnp | grep -E ':(3000|9090|9093|9100)\b'
  ```
- **Solution**: Copy `.env.example` to `.env`, fix any port conflicts in `.env` (e.g., change `GRAFANA_PORT`), or stop the conflicting process.
- **Verification**: Re-run `docker compose config -q && ./scripts/start_monitoring.sh`.

---

## 3. Prometheus Target Showing DOWN
- **Problem**: In Prometheus UI (`http://<host>:9090/targets`), `node-exporter` shows state `DOWN`.
- **Possible Cause**: `node-exporter` container stopped, container is on a different Docker network, or target hostname/port in `prometheus/prometheus.yml` is incorrect.
- **Investigation Command**:
  ```bash
  docker compose ps
  docker network inspect monitoring-net
  docker exec monitoring-prometheus wget -qO- http://node-exporter:9100/metrics | head -n 5
  ```
- **Solution**: Restart `node-exporter` (`docker compose up -d node-exporter`) or attach it to `monitoring-net`.
- **Verification**: Refresh `http://<host>:9090/targets` and verify `State = UP`.

---

## 4. Node Exporter Unavailable
- **Problem**: `curl http://localhost:9100/metrics` fails with connection refused.
- **Possible Cause**: Container crash-looping due to volume mount permission/path issues or missing flags.
- **Investigation Command**:
  ```bash
  docker logs --tail 50 monitoring-node-exporter
  docker inspect monitoring-node-exporter --format '{{.State.Status}} {{.State.ExitCode}}'
  ```
- **Solution**: Inspect the error in `docker logs`, correct `docker-compose.yml`, and run `docker compose up -d --force-recreate node-exporter`.
- **Verification**: `curl -sSf http://localhost:9100/metrics | head -n 5` returns metric lines.

---

## 5. Grafana Dashboard Not Loading
- **Problem**: Logging into Grafana shows no pre-loaded dashboard under **Infrastructure Monitoring**.
- **Possible Cause**: Provisioning volume mount path mismatch, invalid JSON in `server-monitoring.json`, or `dashboard.yml` pointing to the wrong directory.
- **Investigation Command**:
  ```bash
  docker logs --tail 100 monitoring-grafana | grep -i -E "provision|dashboard|error"
  jq empty grafana/dashboards/server-monitoring.json
  ```
- **Solution**: Ensure `grafana/dashboards/server-monitoring.json` is valid JSON and `docker-compose.yml` mounts `./grafana/dashboards:/var/lib/grafana/dashboards:ro`, then restart Grafana:
  ```bash
  docker compose restart grafana
  ```
- **Verification**: Open **Dashboards → Infrastructure Monitoring** in Grafana and confirm `AWS EC2 Linux Server Monitoring Dashboard` appears.

---

## 6. Prometheus Datasource Connection Failure
- **Problem**: Grafana panels show `Bad Gateway` or `Post "http://prometheus:9090/api/v1/query": dial tcp: lookup prometheus`.
- **Possible Cause**: Prometheus container is not running, Prometheus failed config validation on startup, or containers are not sharing `monitoring-net`.
- **Investigation Command**:
  ```bash
  docker logs --tail 50 monitoring-prometheus
  docker exec monitoring-grafana wget -qO- http://prometheus:9090/-/healthy
  ```
- **Solution**: Validate `prometheus.yml` with `promtool check config`, restart Prometheus (`docker compose up -d prometheus`), and test the datasource in Grafana **Connections → Data sources**.
- **Verification**: Grafana **Save & test** displays `Successfully queried the Prometheus API`.

---

## 7. Alert Not Firing
- **Problem**: CPU/Memory/Disk exceeded threshold, but no alert appears in Alertmanager.
- **Possible Cause**: Duration did not exceed the `for: 2m` window yet, `alerts.yml` was not loaded, or Prometheus cannot reach `alertmanager:9093`.
- **Investigation Command**:
  ```bash
  docker exec monitoring-prometheus promtool check rules /etc/prometheus/alerts.yml
  curl -s http://localhost:9090/api/v1/rules | jq '.data.groups[].rules[] | {name: .name, state: .state}'
  docker logs --tail 50 monitoring-prometheus | grep -i alertmanager
  ```
- **Solution**: Wait for the full `for` duration (2 minutes) after the PromQL expression becomes true; fix any syntax errors in `alerts.yml` and reload Prometheus (`curl -X POST http://localhost:9090/-/reload`).
- **Verification**: Confirm alert state moves `inactive → pending → firing` in `http://<host>:9090/alerts` and appears in `http://<host>:9093`.

---

## 8. Disk Metrics Missing
- **Problem**: `Disk Usage (%)` panel in Grafana shows `No data` or `N/A`.
- **Possible Cause**: `--path.rootfs=/rootfs` flag or `/:/rootfs:ro` mount missing on `node-exporter`, or `mountpoint="/"` filter excluded the target filesystem.
- **Investigation Command**:
  ```bash
  curl -s http://localhost:9100/metrics | grep '^node_filesystem_avail_bytes' | head -n 15
  ```
- **Solution**: Check the actual `mountpoint` and `fstype` labels returned by Node Exporter and ensure `docker-compose.yml` mounts `/:/rootfs:ro` with `--path.rootfs=/rootfs`.
- **Verification**: Query `node_filesystem_avail_bytes{mountpoint="/"}` in Prometheus Graph UI (`:9090/graph`) and confirm non-empty results.

---

## 9. Incorrect Port Mappings
- **Problem**: Containers are `Up`, but browser cannot reach `3000`, `9090`, or `9093`.
- **Possible Cause**: `BIND_IP=127.0.0.1` is set in `.env` while accessing via EC2 Public IP, or port numbers in `.env` differ from URL.
- **Investigation Command**:
  ```bash
  docker compose port grafana 3000
  ss -tulnp | grep -E ':(3000|9090|9093)'
  ```
- **Solution**: Either use SSH port forwarding (`ssh -L 3000:localhost:3000 ...`) when `BIND_IP=127.0.0.1`, or set `BIND_IP=0.0.0.0` (protected by AWS Security Group IP restrictions) and run `docker compose up -d`.
- **Verification**: `docker compose port grafana 3000` shows the expected IP/port binding and `curl http://localhost:3000/api/health` succeeds.

---

## 10. AWS Security Group Connectivity Problems
- **Problem**: Services respond locally via `curl localhost:3000` on EC2, but browser connection from your laptop times out.
- **Possible Cause**: AWS Security Group inbound rules do not permit your current public IPv4 address on TCP `3000`/`9090`/`9093`, or Ubuntu `ufw` is blocking the port, or your ISP assigned a new public IP.
- **Investigation Command**:
  ```bash
  # On EC2:
  sudo ufw status verbose
  curl -sSf http://localhost:3000/api/health
  # On local machine:
  curl -I --connect-timeout 5 http://<EC2_PUBLIC_IP>:3000
  ```
- **Solution**: Update the EC2 Security Group inbound rule source to your current **My IP** (`/32`), or connect securely via SSH tunnel (`ssh -i key.pem -L 3000:localhost:3000 ubuntu@<EC2_PUBLIC_IP>`). Check Network ACLs if using a custom VPC subnet.
- **Verification**: Browser loads `http://<EC2_PUBLIC_IP>:3000` (or `http://localhost:3000` via SSH tunnel).
