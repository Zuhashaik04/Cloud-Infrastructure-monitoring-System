#!/usr/bin/env bash
# ==============================================================================
# Script: check_memory_usage.sh
# Purpose: Display total, used, and available RAM and warn when utilization
#          exceeds 85%.
# Usage:   ./scripts/check_memory_usage.sh
# ==============================================================================

set -euo pipefail

WARN_THRESHOLD=85
EXIT_CODE=0

if ! command -v free >/dev/null 2>&1 || ! command -v awk >/dev/null 2>&1; then
  echo "[ERROR] Required commands 'free' and 'awk' are not available." >&2
  exit 1
fi

# Read memory values in megabytes using MemAvailable for accurate Linux reporting
read -r total_mb used_mb avail_mb used_pct <<< "$(
  free -m | awk '/^Mem:/ {
    total=$2;
    avail=$7;
    if (avail == "" || avail == 0) { avail=$4; }
    used=total - avail;
    pct=(used / total) * 100;
    printf "%d %d %d %.2f", total, used, avail, pct
  }'
)"

used_int="${used_pct%.*}"

echo "========================================================================"
echo "                    MEMORY UTILIZATION CHECK"
echo "========================================================================"
echo "Total RAM      : ${total_mb} MB"
echo "Used RAM       : ${used_mb} MB"
echo "Available RAM  : ${avail_mb} MB"
echo "Utilization    : ${used_pct}%"
echo "Warn Threshold : ${WARN_THRESHOLD}%"
echo "------------------------------------------------------------------------"

if (( used_int > WARN_THRESHOLD )); then
  echo "[WARNING] Memory utilization (${used_pct}%) exceeds ${WARN_THRESHOLD}%!"
  EXIT_CODE=1
else
  echo "[OK] Memory utilization (${used_pct}%) is within safe limits."
fi

exit "${EXIT_CODE}"
