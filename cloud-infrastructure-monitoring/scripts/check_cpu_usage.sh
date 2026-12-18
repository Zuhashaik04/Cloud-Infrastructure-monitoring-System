#!/usr/bin/env bash
# ==============================================================================
# Script: check_cpu_usage.sh
# Purpose: Display CPU model/core count, sample /proc/stat over 1 second to
#          compute CPU utilization, and warn when utilization exceeds 80%.
# Usage:   ./scripts/check_cpu_usage.sh
# ==============================================================================

set -euo pipefail

WARN_THRESHOLD=80
EXIT_CODE=0

if [[ ! -r /proc/stat ]] || ! command -v awk >/dev/null 2>&1; then
  echo "[ERROR] /proc/stat or 'awk' is unavailable." >&2
  exit 1
fi

CPU_CORES="$(nproc 2>/dev/null || grep -c '^processor' /proc/cpuinfo)"
CPU_MODEL="$(awk -F': ' '/^model name/ {print $2; exit}' /proc/cpuinfo 2>/dev/null || echo 'Unknown CPU')"

# Read two /proc/stat snapshots 1 second apart for accurate live utilization
read -r _ u1 n1 s1 i1 w1 irq1 sirq1 st1 _ < /proc/stat
sleep 1
read -r _ u2 n2 s2 i2 w2 irq2 sirq2 st2 _ < /proc/stat

cpu_pct="$(awk -v u1="$u1" -v n1="$n1" -v s1="$s1" -v i1="$i1" -v w1="$w1" -v irq1="$irq1" -v sirq1="$sirq1" -v st1="$st1" \
               -v u2="$u2" -v n2="$n2" -v s2="$s2" -v i2="$i2" -v w2="$w2" -v irq2="$irq2" -v sirq2="$sirq2" -v st2="$st2" \
  'BEGIN {
    idle1 = i1 + w1;
    idle2 = i2 + w2;
    nonidle1 = u1 + n1 + s1 + irq1 + sirq1 + st1;
    nonidle2 = u2 + n2 + s2 + irq2 + sirq2 + st2;
    totald = (idle2 + nonidle2) - (idle1 + nonidle1);
    idled = idle2 - idle1;
    if (totald <= 0) { printf "0.00"; }
    else { printf "%.2f", ((totald - idled) / totald) * 100; }
  }')"

cpu_int="${cpu_pct%.*}"

echo "========================================================================"
echo "                     CPU UTILIZATION CHECK"
echo "========================================================================"
echo "CPU Model      : ${CPU_MODEL}"
echo "CPU Cores      : ${CPU_CORES}"
echo "CPU Utilization: ${cpu_pct}%"
echo "Warn Threshold : ${WARN_THRESHOLD}%"
echo "------------------------------------------------------------------------"

if (( cpu_int > WARN_THRESHOLD )); then
  echo "[WARNING] CPU utilization (${cpu_pct}%) exceeds ${WARN_THRESHOLD}%!"
  EXIT_CODE=1
else
  echo "[OK] CPU utilization (${cpu_pct}%) is within safe limits."
fi

exit "${EXIT_CODE}"
