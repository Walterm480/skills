#!/bin/bash
# SSH-Wrapper for pvesh and shell-commands on Proxmox node
# Usage:
#   ./pve_ssh.sh "pvesh get /version"
#   ./pve_ssh.sh "qm list"
#   ./pve_ssh.sh "tail -50 /var/log/syslog"

set -e

[[ -n "${PVE_HOST:-}" ]] || { echo "ERROR: PVE_HOST not set. Run: source <(./pve_use.sh <alias>)" >&2; exit 2; }
[[ -n "${PVE_SSH_USER:-}" ]] || { echo "ERROR: PVE_SSH_USER not set" >&2; exit 2; }

SSH_KEY_FLAG=""
[[ -n "${PVE_SSH_KEY:-}" ]] && SSH_KEY_FLAG="-i ${PVE_SSH_KEY/#\~/$HOME}"

CMD="${1:?command required}"

# shellcheck disable=SC2086
ssh -o StrictHostKeyChecking=no \
    -o BatchMode=yes \
    $SSH_KEY_FLAG \
    "${PVE_SSH_USER}@${PVE_HOST}" \
    "$CMD"
