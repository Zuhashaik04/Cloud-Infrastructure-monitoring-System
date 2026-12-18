#!/usr/bin/env bash
# ==============================================================================
# Script: install_dependencies.sh
# Purpose: Install Docker Engine, Docker Compose plugin, and monitoring utilities
#          on Ubuntu Linux (22.04 LTS / 24.04 LTS).
# Usage:   chmod +x scripts/install_dependencies.sh && ./scripts/install_dependencies.sh
# ==============================================================================

set -euo pipefail

# Color helpers for clear terminal output
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

log_info()  { echo -e "${GREEN}[INFO]${NC} $*"; }
log_warn()  { echo -e "${YELLOW}[WARN]${NC} $*"; }
log_error() { echo -e "${RED}[ERROR]${NC} $*" >&2; }

# Verify Ubuntu/Debian OS before proceeding
if [[ ! -f /etc/os-release ]]; then
  log_error "/etc/os-release not found. This script is designed for Ubuntu Linux."
  exit 1
fi

# shellcheck disable=SC1091
source /etc/os-release
if [[ "${ID:-}" != "ubuntu" && "${ID_LIKE:-}" != *"debian"* ]]; then
  log_error "Unsupported OS: ${PRETTY_NAME:-unknown}. Please install Docker manually."
  exit 1
fi

# Determine sudo prefix if not running as root
SUDO=""
if [[ "${EUID}" -ne 0 ]]; then
  if ! command -v sudo >/dev/null 2>&1; then
    log_error "This script requires root privileges or sudo."
    exit 1
  fi
  SUDO="sudo"
fi

log_info "Detected OS: ${PRETTY_NAME:-Ubuntu}"
log_info "Updating apt package index..."
${SUDO} apt-get update -y

log_info "Installing prerequisite packages (ca-certificates, curl, gnupg, lsb-release, jq, net-tools)..."
${SUDO} apt-get install -y \
  ca-certificates \
  curl \
  gnupg \
  lsb-release \
  jq \
  net-tools

# Install Docker Engine from the official Docker apt repository if missing
if command -v docker >/dev/null 2>&1; then
  log_info "Docker is already installed: $(docker --version)"
else
  log_info "Installing Docker Engine and Docker Compose plugin..."
  ${SUDO} install -m 0755 -d /etc/apt/keyrings
  if [[ ! -f /etc/apt/keyrings/docker.asc ]]; then
    ${SUDO} curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
    ${SUDO} chmod a+r /etc/apt/keyrings/docker.asc
  fi

  ARCH="$(dpkg --print-architecture)"
  CODENAME="${VERSION_CODENAME:-$(lsb_release -cs)}"
  echo \
    "deb [arch=${ARCH} signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu ${CODENAME} stable" | \
    ${SUDO} tee /etc/apt/sources.list.d/docker.list >/dev/null

  ${SUDO} apt-get update -y
  ${SUDO} apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
fi

# Ensure Docker service is enabled and running
if command -v systemctl >/dev/null 2>&1; then
  ${SUDO} systemctl enable docker >/dev/null 2>&1 || true
  ${SUDO} systemctl start docker
fi

# Add the invoking user to the docker group so sudo is not required for docker commands
TARGET_USER="${SUDO_USER:-${USER:-}}"
if [[ -n "${TARGET_USER}" && "${TARGET_USER}" != "root" ]]; then
  if ! id -nG "${TARGET_USER}" | grep -qw docker; then
    ${SUDO} usermod -aG docker "${TARGET_USER}"
    log_warn "Added user '${TARGET_USER}' to the 'docker' group."
    log_warn "Log out and log back in (or run 'newgrp docker') for group membership to take effect."
  fi
fi

log_info "Verifying installed versions:"
docker --version
docker compose version
log_info "Dependency installation completed successfully."
