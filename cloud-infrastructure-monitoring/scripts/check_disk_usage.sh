#!/usr/bin/env bash
# ==============================================================================
# Script: check_disk_usage.sh
# Purpose: Inspect mounted disk partitions, compute utilization, and emit
#          WARNING (>80%) or CRITICAL (>90%) alerts.
# Usage:   ./scripts/check_disk_usage.sh
# ==============================================================================

set -euo pipefail

WARN_THRESHOLD=80
CRIT_THRESHOLD=90
EXIT_CODE=0

if ! command -v df >/dev/null 2>&1 || ! command -v awk >/dev/null 2>&1; then
  echo "[ERROR] Required commands 'df' and 'awk' are not available." >&2
  exit 1
fi

echo "========================================================================"
echo "                    DISK UTILIZATION CHECK"
echo "  Thresholds: WARNING > ${WARN_THRESHOLD}% | CRITICAL > ${CRIT_THRESHOLD}%"
echo "========================================================================"
printf "%-25s %-10s %-10s %-10s %-8s %-15s %s\n" "Filesystem" "Size" "Used" "Avail" "Use%" "Mountpoint" "Status"
echo "------------------------------------------------------------------------"

while read -r fs size used avail pct mount; do
  pct_num="${pct%\%}"
  if ! [[ "${pct_num}" =~ ^[0-9]+$ ]]; then
    continue
  fi

  status="OK"
  if (( pct_num > CRIT_THRESHOLD )); then
    status="CRITICAL"
    EXIT_CODE=2
  elif (( pct_num > WARN_THRESHOLD )); then
    status="WARNING"
    if (( EXIT_CODE < 1 )); then
      EXIT_CODE=1
    fi
  fi

  printf "%-25s %-10s %-10s %-10s %-8s %-15s %s\n" \
    "${fs:0:24}" "${size}" "${used}" "${avail}" "${pct}" "${mount:0:14}" "${status}"
done < <(df -hP -x tmpfs -x devtmpfs -x squashfs -x overlay 2>/dev/null | awk 'NR>1 {print $1, $2, $3, $4, $5, $6}')

echo "------------------------------------------------------------------------"
if (( EXIT_CODE == 2 )); then
  echo "[CRITICAL] One or more disk partitions exceed ${CRIT_THRESHOLD}% utilization!"
elif (( EXIT_CODE == 1 )); then
  echo "[WARNING] One or more disk partitions exceed ${WARN_THRESHOLD}% utilization."
else
  echo "[OK] All monitored disk partitions are below ${WARN_THRESHOLD}% utilization."
fi

exit "${EXIT_CODE}"
