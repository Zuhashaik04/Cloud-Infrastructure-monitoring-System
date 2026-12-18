#!/usr/bin/env bash
# ==============================================================================
# Script: generate_incident_report.sh
# Purpose: Generate a timestamped system health and incident triage report
#          containing CPU, memory, disk, uptime, and container status.
# Usage:   ./scripts/generate_incident_report.sh
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
REPORT_DIR="${PROJECT_ROOT}/reports"
TIMESTAMP="$(date -u '+%Y%m%d-%H%M%S')"
REPORT_FILE="${REPORT_DIR}/incident-report-${TIMESTAMP}.md"

mkdir -p "${REPORT_DIR}"

# Run child diagnostic scripts safely (capture output even if thresholds trigger non-zero exit)
run_check() {
  local script_path="$1"
  if [[ -x "${script_path}" ]]; then
    "${script_path}" || true
  elif [[ -f "${script_path}" ]]; then
    bash "${script_path}" || true
  else
    echo "Script not found: ${script_path}"
  fi
}

{
  echo "# Automated System Health & Incident Report"
  echo ""
  echo "- **Generated (UTC)**: $(date -u '+%Y-%m-%d %H:%M:%S UTC')"
  echo "- **Hostname**: $(hostname -f 2>/dev/null || hostname)"
  echo "- **Uptime**: $(uptime -p 2>/dev/null || uptime)"
  echo "- **Load Average**: $(cat /proc/loadavg 2>/dev/null || echo 'N/A')"
  echo ""
  echo "## 1. CPU Utilization"
  echo '```text'
  run_check "${SCRIPT_DIR}/check_cpu_usage.sh"
  echo '```'
  echo ""
  echo "## 2. Memory Utilization"
  echo '```text'
  run_check "${SCRIPT_DIR}/check_memory_usage.sh"
  echo '```'
  echo ""
  echo "## 3. Disk Utilization"
  echo '```text'
  run_check "${SCRIPT_DIR}/check_disk_usage.sh"
  echo '```'
  echo ""
  echo "## 4. Top 5 Processes by CPU and Memory"
  echo '```text'
  ps -eo pid,ppid,comm,%cpu,%mem --sort=-%cpu | head -n 6
  echo "---"
  ps -eo pid,ppid,comm,%cpu,%mem --sort=-%mem | head -n 6
  echo '```'
  echo ""
  echo "## 5. Monitoring Containers Status"
  echo '```text'
  if command -v docker >/dev/null 2>&1 && docker info >/dev/null 2>&1; then
    (cd "${PROJECT_ROOT}" && docker compose ps) || echo "Could not inspect docker compose stack."
  else
    echo "Docker daemon unavailable or not running."
  fi
  echo '```'
} > "${REPORT_FILE}"

echo "[INFO] Incident report generated: ${REPORT_FILE}"
