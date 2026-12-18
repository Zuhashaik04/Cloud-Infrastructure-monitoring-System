# Incident 02: High Memory Utilization

- **Incident ID**: INC-002
- **Severity**: Warning (Escalates to Critical if Linux OOM Killer terminates services)
- **Affected Component**: AWS EC2 Ubuntu Linux RAM (`memory`)
- **Alert Rule**: `HighMemoryUsage` (`prometheus/alerts.yml`)

---

## 1. Problem Description
Available RAM on the Ubuntu Linux server drops below 15% (utilization exceeds **85%**) for more than **2 minutes**. On small EC2 instances (e.g., `t2.micro` with 1 GB RAM or `t3.small` with 2 GB RAM), memory exhaustion can trigger the Linux Out-Of-Memory (OOM) killer and crash Prometheus, Grafana, or application containers.

## 2. Symptoms
- Prometheus alert `HighMemoryUsage` fires after 2 minutes.
- Grafana `Memory Usage (%)` gauge turns yellow/red (>85%).
- Heavy swap thrashing (if swap is enabled) or sudden container restarts due to `OOMKilled`.
- Slow disk/application response caused by page cache starvation.

## 3. Detection Method
- **Automated Alerting**: Prometheus rule `(1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) * 100 > 85` for `2m`.
- **Dashboard**: Grafana `Memory Usage (%)` and `Memory Utilization Over Time`.
- **CLI Automation**: `./scripts/check_memory_usage.sh` outputs `[WARNING]` with exit code `1`.

## 4. Safe Simulation Method (Test Environment Only)
> **Warning**: Allocate less than total RAM (e.g., 75%–90% with a strict timeout) so you do not crash SSH on a 1 GB instance.

```bash
# Calculate ~88% of total RAM in MB safely and hold for 180 seconds using stress-ng
sudo apt-get install -y stress-ng
MEM_ALLOC_MB=$(awk '/MemTotal:/ {printf "%d", ($2/1024)*0.88}' /proc/meminfo)
stress-ng --vm 1 --vm-bytes "${MEM_ALLOC_MB}M" --vm-keep --timeout 180s
```

## 5. Investigation Commands & Rationale

| Command | Why It Is Used |
| :--- | :--- |
| `./scripts/check_memory_usage.sh` | Reports Total, Used, and Available RAM and checks against the 85% threshold. |
| `free -m` | Distinguishes actually unavailable memory (`available`) from reclaimable Linux page `buff/cache`. |
| `ps -eo pid,ppid,user,%mem,rss,comm --sort=-%mem \| head -n 15` | Finds the top processes ranked by Resident Set Size (`RSS`) and memory percentage. |
| `dmesg -T \| grep -i -E "oom\|killed process"` | Checks kernel ring buffer to verify whether the Linux OOM Killer terminated any processes. |
| `docker stats --no-stream` | Identifies memory consumption per running Docker container. |
| `cat /proc/meminfo \| head -n 15` | Provides granular kernel memory accounting (`MemTotal`, `MemFree`, `MemAvailable`, `Cached`, `SwapCached`). |

## 6. Root Cause
An application or test allocation consumed >85% of physical RAM without releasing pages, shrinking `MemAvailable` below safe operating headroom.

## 7. Resolution Steps
1. Identify the highest memory-consuming process or container:
   ```bash
   ps -eo pid,user,%mem,rss,comm --sort=-%mem | head -n 10
   ```
2. If the process is a test/runaway workload, terminate it cleanly:
   ```bash
   kill -15 <PID>
   ```
3. If a Docker container has a memory leak, inspect logs and restart it:
   ```bash
   docker logs --tail 50 <container_name>
   docker restart <container_name>
   ```
4. If the workload legitimately needs more memory than `t2.micro` (1 GB) provides, configure a swap file on the test host or resize the EC2 instance type (e.g., to `t3.small` or `t3.medium`).

## 8. Verification Steps
1. Execute `./scripts/check_memory_usage.sh` and verify `[OK]` status (<85%).
2. Confirm `HighMemoryUsage` clears in Prometheus (`http://<host>:9090/alerts`) and Alertmanager (`http://<host>:9093`).
3. Confirm in Grafana that `Memory Utilization Over Time` drops back to normal levels and no containers are restarting (`docker compose ps`).

## 9. Preventive Measures
- Right-size EC2 instance memory (`t3.small` 2 GB+ recommended when running full monitoring + application workloads).
- Enforce container memory limits in `docker-compose.yml` to prevent one container from starving the entire host.
- Always monitor `MemAvailable` rather than `MemFree` so Linux disk cache is not mistaken for a memory leak.
