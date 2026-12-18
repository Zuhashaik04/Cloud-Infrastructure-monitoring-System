#!/usr/bin/env bash
# ==============================================================================
# Script: stop_monitoring.sh
# Purpose: Safely stop all monitoring containers while preserving persistent
#          Docker volumes (Prometheus TSDB, Grafana dashboards/users, Alertmanager).
# Usage:   ./scripts/stop_monitoring.sh
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

log_info()  { echo -e "${GREEN}[INFO]${NC} $*"; }
log_error() { echo -e "${RED}[ERROR]${NC} $*" >&2; }

if ! command -v docker >/dev/null 2>&1; then
  log_error "Docker is not installed."
  exit 1
fi

if ! docker compose version >/dev/null 2>&1; then
  log_error "Docker Compose v2 plugin is not available."
  exit 1
fi

cd "${PROJECT_ROOT}"

if [[ ! -f "${PROJECT_ROOT}/docker-compose.yml" ]]; then
  log_error "docker-compose.yml not found in ${PROJECT_ROOT}"
  exit 1
fi

log_info "Stopping monitoring containers safely (preserving persistent volumes)..."
docker compose down

log_info "Monitoring stack stopped. Volumes remain intact."
docker compose ps
