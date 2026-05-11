#!/bin/bash
# ssh_exec.sh - Führt einen Befehl auf einem Remote-Host via SSH aus
# Usage: ssh_exec.sh <host> <user> <key_path> <command>

HOST="$1"
USER="$2"
KEY="$3"
CMD="$4"

if [ -z "$HOST" ] || [ -z "$USER" ] || [ -z "$CMD" ]; then
  echo "Usage: ssh_exec.sh <host> <user> <key_path> <command>"
  exit 1
fi

SSH_OPTS="-o StrictHostKeyChecking=no -o ConnectTimeout=10 -o BatchMode=yes"

if [ -n "$KEY" ] && [ -f "$KEY" ]; then
  ssh $SSH_OPTS -i "$KEY" "$USER@$HOST" "$CMD"
else
  ssh $SSH_OPTS "$USER@$HOST" "$CMD"
fi
