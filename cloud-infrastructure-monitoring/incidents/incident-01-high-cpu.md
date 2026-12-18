# Incident 01: High CPU Utilization

- **Incident ID**: INC-001
- **Severity**: Warning (Escalates to Critical if sustained >95% causing SSH/app unresponsiveness)
- **Affected Component**: AWS EC2 Ubuntu Linux Compute (`cpu`)
- **Alert Rule**: `HighCPUUsage` (`prometheus/alerts.yml`)

---

## 1. Problem Description
The Ubuntu Linux EC2 instance experiences sustained CPU utilization above **80%** for more than **2 minutes**, causing increased system load average, slow application response times, and potential CPU credit exhaustion on burstable AWS instances (such as `t2.micro` or `t3.micro`).

## 2. Symptoms
- Prometheus alert `HighCPUUsage` transitions from `Pending` to `Firing`.
- Grafana `CPU Usage (%)` gauge turns yellow/red and `CPU Utilization Over Time` crosses the 80% threshold line.
- `CPU Load Average` (`node_load1`, `node_load5`) rises above the total vCPU count.
- SSH terminal commands feel sluggish.

## 3. Detection Method
- **Automated Alerting**: Prometheus evaluates `100 - (avg by (instance) (rate(node_cpu_seconds_total{mode="idle"}[2m])) * 100) > 80` for `2m` and routes the alert to Alertmanager.
- **Dashboard**: Grafana panel `CPU Usage (%)` and `CPU Load Average`.
- **CLI Automation**: `./scripts/check_cpu_usage.sh` returns `[WARNING]` and exit code `1`.

## 4. Safe Simulation Method (Test Environment Only)
> **Warning**: Run only on your dedicated lab/test EC2 instance—never on production workloads.

Simulate CPU saturation safely for 180 seconds using `stress-ng` (or a bounded `yes` subshell):
```bash
# Option A (Recommended): Using stress-ng for 3 minutes across all cores
sudo apt-get install -y stress-ng
stress-ng --cpu "$(nproc)" --timeout 180s

# Option B (No extra packages): Bounded background loop, auto-cleaned after 180s
timeout 180s bash -c 'for i in $(seq 1 "$(nproc)"); do yes > /dev/null & done; wait'
```

## 5. Investigation Commands & Rationale

| Command | Why It Is Used |
| :--- | :--- |
| `./scripts/check_cpu_usage.sh` | Quickly verifies live CPU utilization against the 80% threshold and shows core count. |
| `uptime` | Checks 1-, 5-, and 15-minute load averages to see whether CPU pressure is rising or subsiding. |
| `ps -eo pid,ppid,user,%cpu,%mem,stat,comm --sort=-%cpu \| head -n 15` | Lists the top 15 processes consuming CPU, revealing the exact PID and binary name. |
| `top -b -n 1 \| head -n 20` | Shows CPU breakdown across user space (`us`), kernel space (`sy`), I/O wait (`wa`), and steal time (`st`—important on AWS shared hosts). |
| `vmstat 1 5` | Samples context switches, run queue depth (`r`), and CPU wait states over 5 seconds. |
| `journalctl -u docker --since "15 minutes ago"` | Checks whether a runaway container or restart loop is driving CPU usage. |

## 6. Root Cause
A compute-intensive process (simulated by `stress-ng` or a runaway script/loop) occupied all available CPU cores, saturating the Linux scheduler run queue and pushing CPU utilization above 80% for over 2 minutes.

## 7. Resolution Steps
1. Identify the offending PID from `ps -eo pid,user,%cpu,comm --sort=-%cpu | head -n 10`.
2. Inspect the process before stopping it to confirm it is non-essential or stuck:
   ```bash
   ps -fp <PID>
   ```
3. Gracefully terminate the runaway process with `SIGTERM` first:
   ```bash
   kill -15 <PID>
   ```
4. Only if the process ignores `SIGTERM` after 10–15 seconds, force-stop it:
   ```bash
   kill -9 <PID>
   ```
5. If a Docker container caused the spike, inspect its logs and restart or constrain CPU limits:
   ```bash
   docker stats --no-stream
   docker logs --tail 50 <container_name>
   ```

## 8. Verification Steps
1. Run `./scripts/check_cpu_usage.sh` and confirm output returns `[OK]` below 80%.
2. Check Prometheus **Alerts** tab (`http://<host>:9090/alerts`) and confirm `HighCPUUsage` returns to `Inactive` (or `Resolved` in Alertmanager).
3. Verify on Grafana that `CPU Usage (%)` and `CPU Load Average` return to baseline.

## 9. Preventive Measures
- Set Docker CPU resource limits (`deploy.resources.limits.cpus`) on application containers.
- Monitor AWS EC2 `CPUCreditBalance` in CloudWatch when using `t2`/`t3` burstable instances, or upgrade instance family if baseline CPU stays high.
- Configure application timeouts and worker concurrency caps to prevent infinite CPU loops.
