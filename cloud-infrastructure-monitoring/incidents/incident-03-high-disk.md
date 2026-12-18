# Incident 03: High Disk Utilization

- **Incident ID**: INC-003
- **Severity**: Warning (>85%) / Critical (>90%)
- **Affected Component**: AWS EC2 Root EBS Volume / Mounted Filesystem (`disk`)
- **Alert Rule**: `HighDiskUsage` (`prometheus/alerts.yml`)

---

## 1. Problem Description
Disk utilization on the root filesystem (`/`) or an attached EBS data volume exceeds **85%** for more than **2 minutes**. Left unchecked, a 100% full disk stops Prometheus TSDB writes, prevents Docker from writing logs, and can block SSH or system updates.

## 2. Symptoms
- Prometheus alert `HighDiskUsage` fires for the affected mountpoint.
- Grafana `Disk Usage (%)` gauge turns yellow (>85%) or red (>90%).
- Application logs report `No space left on device` (`ENOSPC`).
- `./scripts/check_disk_usage.sh` reports `WARNING` or `CRITICAL`.

## 3. Detection Method
- **Automated Alerting**: Prometheus evaluates `(1 - (node_filesystem_avail_bytes{...} / node_filesystem_size_bytes{...})) * 100 > 85` for `2m`.
- **Dashboard**: Grafana `Disk Usage (%)` gauge.
- **CLI Automation**: `./scripts/check_disk_usage.sh` displays partition-by-partition percentages and exit code `1` (>80%) or `2` (>90%).

## 4. Safe Simulation Method (Test Environment Only)
> **Warning**: Never fill disk to 100%! Target ~88% utilization on `/tmp/test_disk_fill.bin` and delete it immediately after verification.

```bash
# Inspect current free space on / first
df -h /

# Calculate how many MB to allocate safely to reach ~88% usage (example: create a temporary file)
# Adjust COUNT_MB based on your actual available space so at least 10% remains free!
fallocate -l 500M /tmp/test_disk_fill.bin   # Adjust size for your test EBS volume

# Clean up immediately after verifying the alert:
rm -f /tmp/test_disk_fill.bin
```

## 5. Investigation Commands & Rationale

| Command | Why It Is Used |
| :--- | :--- |
| `./scripts/check_disk_usage.sh` | Identifies which exact mountpoint exceeded 80% or 90% utilization. |
| `df -hT` | Shows filesystem capacity, used space, available space, and filesystem type. |
| `df -i` | Checks **inode** exhaustion—a disk can appear to have free GBs while 100% of inodes are consumed by millions of tiny files. |
| `sudo du -xhd 1 / \| sort -hr \| head -n 15` | Pinpoints which top-level directory (`/var`, `/tmp`, `/home`) consumes the most space on the same filesystem. |
| `sudo find /var/log -type f -size +50M -exec ls -lh {} +` | Locates oversized log files larger than 50 MB. |
| `docker system df` | Shows disk usage consumed by Docker images, stopped containers, build cache, and volumes. |
| `sudo lsof +L1` | Finds deleted files still held open by running processes (space is not reclaimed until the process closes the file descriptor or restarts). |

## 6. Root Cause
Unbounded temporary files, unrotated application/system logs, or accumulated unused Docker images/containers consumed >85% of the EBS volume.

## 7. Resolution Steps
1. Remove known temporary test files or old compressed logs:
   ```bash
   rm -f /tmp/test_disk_fill.bin
   ```
2. Safely trim systemd journal logs older than 7 days (never delete active binary files blindly):
   ```bash
   sudo journalctl --vacuum-time=7d
   ```
3. Clean up unused Docker build cache and dangling images (without removing active volumes):
   ```bash
   docker image prune -f
   docker builder prune -f
   ```
4. If legitimate data growth caused the shortage, expand the AWS EBS volume in the AWS Console and grow the Linux filesystem (`growpart` + `resize2fs` or `xfs_growfs`).

## 8. Verification Steps
1. Run `./scripts/check_disk_usage.sh` and confirm all partitions show `OK` (<80%).
2. Verify `HighDiskUsage` clears in Prometheus (`http://<host>:9090/alerts`).
3. Confirm Grafana `Disk Usage (%)` gauge returns to green.

## 9. Preventive Measures
- Configure `logrotate` and Docker JSON log size limits (`max-size`, `max-file`) in `/etc/docker/daemon.json`.
- Set explicit Prometheus TSDB retention (`--storage.tsdb.retention.time=15d` in `docker-compose.yml`).
- Schedule periodic disk usage checks and maintain at least 20% headroom on EBS volumes.
