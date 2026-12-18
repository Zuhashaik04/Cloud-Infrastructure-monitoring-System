#!/usr/bin/env bash
# ==============================================================================
# Script: start_monitoring.sh
# Purpose: Validate prerequisites, ensure .env exists, and start the Docker
#          Compose monitoring stack (Prometheus, Grafana, Node Exporter, Alertmanager).
# Usage:   ./scripts/start_monitoring.sh
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

log_info()  { echo -e "${GREEN}[INFO]${NC} $*"; }
log_warn()  { echo -e "${YELLOW}[WARN]${NC} $*"; }
log_error() { echo -e "${RED}[ERROR]${NC} $*" >&2; }

# Validate Docker & Docker Compose availability
if ! command -v docker >/dev/null 2>&1; then
  log_error "Docker is not installed. Run ./scripts/install_dependencies.sh first."
  exit 1
fi

if ! docker compose version >/dev/null 2>&1; then
  log_error "Docker Compose v2 plugin ('docker compose') is not available."
  exit 1
fi

if ! docker info >/dev/null 2>&1; then
  log_error "Docker daemon is not running or current user lacks permission to access Docker."
  log_error "Try: sudo systemctl start docker  (or: newgrp docker)"
  exit 1
fi

cd "${PROJECT_ROOT}"

# Verify docker-compose.yml exists
if [[ ! -f "${PROJECT_ROOT}/docker-compose.yml" ]]; then
  log_error "docker-compose.yml not found in ${PROJECT_ROOT}"
  exit 1
fi

# Create .env from .env.example if missing
if [[ ! -f "${PROJECT_ROOT}/.env" ]]; then
  if [[ -f "${PROJECT_ROOT}/.env.example" ]]; then
    cp "${PROJECT_ROOT}/.env.example" "${PROJECT_ROOT}/.env"
    log_warn "Created .env from .env.example. Update GRAFANA_ADMIN_PASSWORD in .env before exposing externally."
  else
    log_error ".env and .env.example are both missing."
    exit 1
  fi
fi

log_info "Validating Docker Compose configuration..."
docker compose config -q

log_info "Starting monitoring services in detached mode..."
docker compose up -d

log_info "Current container status:"
docker compose ps

# Load configured ports for helpful summary output
# shellcheck disable=SC1091
source "${PROJECT_ROOT}/.env"
echo ""
log_info "Monitoring stack started successfully!"
echo "  - Prometheus   : http://localhost:${PROMETHEUS_PORT:-9090}"
echo "  - Grafana      : http://localhost:${GRAFANA_PORT:-3000}"
echo "  - Alertmanager : http://localhost:${ALERTMANAGER_PORT:-9093}"
echo "  - Node Exporter: http://localhost:${NODE_EXPORTER_PORT:-9100}/metrics"
