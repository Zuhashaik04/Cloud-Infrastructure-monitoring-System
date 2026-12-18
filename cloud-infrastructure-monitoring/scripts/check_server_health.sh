#!/usr/bin/env bash
# ==============================================================================
# Script: check_server_health.sh
# Purpose: Display a comprehensive Linux server health summary including
#          hostname, OS, uptime, CPU load, RAM, disk, and network status.
# Usage:   ./scripts/check_server_health.sh
# ==============================================================================

set -euo pipefail

# Validate required standard Linux utilities
for cmd in hostname uname uptime free df awk; do
  if ! command -v "${cmd}" >/dev/null 2>&1; then
    echo "[ERROR] Required command '${cmd}' not found." >&2
    exit 1
  fi
done

OS_NAME="Unknown"
if [[ -f /etc/os-release ]]; then
  # shellcheck disable=SC1091
  source /etc/os-release
  OS_NAME="${PRETTY_NAME:-Unknown}"
fi

HOSTNAME_VAL="$(hostname -f 2>/dev/null || hostname)"
KERNEL_VAL="$(uname -r)"
UPTIME_VAL="$(uptime -p 2>/dev/null || uptime)"
LOAD_AVG="$(awk '{print $1, $2, $3}' /proc/loadavg 2>/dev/null || uptime | awk -F'load average:' '{print $2}')"

echo "========================================================================"
echo "                    SERVER HEALTH CHECK SUMMARY"
echo "========================================================================"
echo "Timestamp       : $(date -u '+%Y-%m-%d %H:%M:%S UTC')"
echo "Hostname        : ${HOSTNAME_VAL}"
echo "Operating System: ${OS_NAME}"
echo "Kernel Version  : ${KERNEL_VAL}"
echo "Uptime          : ${UPTIME_VAL}"
echo "CPU Load (1/5/15): ${LOAD_AVG}"
echo ""

echo "--- Memory Utilization ---"
free -h | awk 'NR==1 || NR==2 {print}'
MEM_PCT="$(free | awk '/Mem:/ {printf "%.2f", ($3/$2)*100}')"
echo "RAM Used (%)    : ${MEM_PCT}%"
echo ""

echo "--- Disk Utilization (Local Filesystems) ---"
df -hP -x tmpfs -x devtmpfs -x squashfs 2>/dev/null || df -hP
echo ""

echo "--- Network Interfaces & Listening Monitoring Ports ---"
if command -v ip >/dev/null 2>&1; then
  ip -brief addr show 2>/dev/null || true
elif command -v ifconfig >/dev/null 2>&1; then
  ifconfig -s 2>/dev/null || true
else
  cat /proc/net/dev | awk 'NR>2 {print $1}' | tr -d ':'
fi

echo ""
echo "Active Monitoring Listeners (3000, 9090, 9093, 9100):"
if command -v ss >/dev/null 2>&1; then
  ss -tuln | grep -E ':(3000|9090|9093|9100)\b' || echo "  No monitoring ports currently listening."
elif command -v netstat >/dev/null 2>&1; then
  netstat -tuln | grep -E ':(3000|9090|9093|9100)\b' || echo "  No monitoring ports currently listening."
else
  echo "  Neither 'ss' nor 'netstat' is installed."
fi
echo "========================================================================"
