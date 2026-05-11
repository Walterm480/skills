#!/bin/bash
# install_docker.sh - Installiert Docker auf einem Remote-Server via SSH
# Usage: install_docker.sh <host> <user> [key_path]

HOST="$1"
USER="$2"
KEY="${3:-}"

SSH_OPTS="-o StrictHostKeyChecking=no -o ConnectTimeout=10"
[ -n "$KEY" ] && SSH_OPTS="$SSH_OPTS -i $KEY"

run() {
  ssh $SSH_OPTS "$USER@$HOST" "$1"
}

echo "=== Docker Installation auf $HOST ==="

# OS erkennen
OS=$(run "cat /etc/os-release | grep ^ID= | cut -d= -f2 | tr -d '\"'")
echo "OS: $OS"

case "$OS" in
  ubuntu|debian)
    run "apt-get update -qq"
    run "apt-get install -y -qq ca-certificates curl gnupg"
    run "install -m 0755 -d /etc/apt/keyrings"
    run "curl -fsSL https://download.docker.com/linux/$OS/gpg | gpg --dearmor -o /etc/apt/keyrings/docker.gpg"
    run "chmod a+r /etc/apt/keyrings/docker.gpg"
    run "echo \"deb [arch=\$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/$OS \$(. /etc/os-release && echo \"\$VERSION_CODENAME\") stable\" | tee /etc/apt/sources.list.d/docker.list > /dev/null"
    run "apt-get update -qq"
    run "apt-get install -y -qq docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin"
    run "systemctl enable docker && systemctl start docker"
    ;;
  centos|rhel|fedora)
    run "yum install -y -q yum-utils"
    run "yum-config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo"
    run "yum install -y -q docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin"
    run "systemctl enable docker && systemctl start docker"
    ;;
  *)
    echo "Nicht unterstütztes OS: $OS"
    echo "Verwende convenience script..."
    run "curl -fsSL https://get.docker.com | sh"
    ;;
esac

# Verify
VERSION=$(run "docker --version 2>/dev/null")
echo "Docker installiert: $VERSION"
