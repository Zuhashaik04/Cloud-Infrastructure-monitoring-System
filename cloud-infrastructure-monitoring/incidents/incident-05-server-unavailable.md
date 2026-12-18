# Incident 05: Server or Monitoring Target Unavailable

- **Incident ID**: INC-005
- **Severity**: Critical
- **Affected Component**: Monitored Linux Host / Network Reachability / Scrape Target (`server`)
- **Alert Rule**: `ServerMonitoringFailure` (`prometheus/alerts.yml`)

---

## 1. Problem Description
The monitored Ubuntu server target remains unreachable or absent from Prometheus scrape targets for over **3 minutes** (`up{job="node-exporter"} == 0 or absent(up{job="node-exporter"})`). In real AWS environments, this indicates an EC2 instance crash/stop, Security Group/NACL block, VPC routing disruption, Docker daemon failure, or misconfigured target hostname in `prometheus.yml`.

## 2. Symptoms
- Prometheus fires `ServerMonitoringFailure` (`severity: critical`).
- Alertmanager inhibition rule suppresses duplicate `NodeExporterDown` noise while `ServerMonitoringFailure` is active.
- Grafana displays `DOWN` for `Node Exporter Availability` and gaps across all host panels.
- SSH or ping/TCP probes to the target server fail or time out.

## 3. Detection Method
- **Automated Alerting**: Prometheus rule `up{job="node-exporter"} == 0 or absent(up{job="node-exporter"})` for `3m`.
- **Dashboard**: Grafana `Node Exporter Availability` and `Server Uptime`.
- **Host / AWS Check**: `./scripts/check_server_health.sh` and AWS EC2 Instance Status Checks (`System reachability` / `Instance reachability`).

## 4. Safe Simulation Method (Test Environment Only)
Simulate target unreachability safely without shutting down your entire EC2 instance by temporarily disconnecting `monitoring-node-exporter` from the `monitoring-net` Docker network (simulating a firewall/network partition) for 4 minutes:
```bash
# Disconnect node-exporter from the internal monitoring network
docker network disconnect monitoring-net monitoring-node-exporter

# Wait ~3.5 minutes to observe NodeExporterDown (1m) -> ServerMonitoringFailure (3m)
# Restore network connectivity after testing:
docker network connect monitoring-net monitoring-node-exporter
```

## 5. Investigation Commands & Rationale

| Command | Why It Is Used |
| :--- | :--- |
| `docker compose ps` | Verifies whether the Docker containers are running or exited on the host. |
| `sudo systemctl status docker` | Confirms the Docker daemon itself is active and running. |
| `docker network inspect monitoring-net` | Checks if the target container is attached to `monitoring-net` and resolves via Docker DNS. |
| `docker exec monitoring-prometheus wget -qO- http://node-exporter:9100/metrics \| head -n 5` | Tests end-to-end HTTP reachability *from inside* the Prometheus container to the target. |
| `sudo ufw status verbose` | Checks if host firewall (`ufw`) or `iptables` is blocking local or remote scrape traffic. |
| `ip route` & `ip addr` | Verifies network interfaces and default routing on the Ubuntu host. |
| `aws ec2 describe-instance-status --instance-ids <id>` | (When AWS CLI is configured) Verifies AWS hardware & OS status checks without console login. |

## 6. Root Cause
Network isolation between Prometheus and the monitored Node Exporter target (simulated via Docker network disconnect; in AWS production, commonly caused by Security Group rule drift, stopped EC2 instance, or host firewall misconfiguration).

## 7. Resolution Steps
1. For the Docker network simulation, reconnect the target to `monitoring-net`:
   ```bash
   docker network connect monitoring-net monitoring-node-exporter
   ```
2. If Docker daemon stopped on the EC2 host:
   ```bash
   sudo systemctl start docker
   ./scripts/start_monitoring.sh
   ```
3. If an AWS EC2 instance failed status checks or stopped:
   - Inspect **System Log** and **Instance Screenshot** in the EC2 Console.
   - Verify **Security Group** inbound rules allow TCP `9100` (if remote scraping) from the Prometheus server's security group or private IP.
   - Reboot or start the EC2 instance if stopped/hung.

## 8. Verification Steps
1. Test reachability from Prometheus container:
   ```bash
   docker exec monitoring-prometheus wget -qO- http://node-exporter:9100/metrics | head -n 5
   ```
2. Confirm Prometheus **Targets** (`http://<host>:9090/targets`) shows `node-exporter` as **UP**.
3. Verify `ServerMonitoringFailure` resolves in Prometheus and Alertmanager.
4. Run `./scripts/check_server_health.sh` to verify host health.

## 9. Preventive Measures
- Enable AWS CloudWatch **StatusCheckFailed** alarms with automated EC2 recovery for hardware failures.
- Manage AWS Security Groups and `prometheus.yml` via Infrastructure-as-Code / Git reviews so network rules are not accidentally altered.
- Run Prometheus on a separate monitoring node in multi-server production deployments so a single-server outage does not take down Prometheus itself.
