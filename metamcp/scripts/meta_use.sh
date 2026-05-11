#!/bin/bash
# MetaMCP profile switcher
# Usage:
#   source <(./meta_use.sh main)         # activate profile
#   ./meta_use.sh list                   # list profiles
#   ./meta_use.sh status                 # show current
#
# Reads tokens from env-vars (TOKEN_VAR / SESSION_VAR per profile).

set -e

# ─── Profiles ──────────────────────────────────────────────
declare -A HOST PORT TOKEN_VAR SESSION_VAR DESC

# internal (DEFAULT) — fuer red/hermes via Container-DNS auf traefik_net
HOST[internal]=metamcp
PORT[internal]=12008
TOKEN_VAR[internal]=METAMCP_API_KEY_MAIN
SESSION_VAR[internal]=METAMCP_SESSION_MAIN
DESC[internal]="container DNS (traefik_net), default for red/hermes"

# main — fuer LAN-Clients via macvlan-IP
HOST[main]=192.168.80.207
PORT[main]=12008
TOKEN_VAR[main]=METAMCP_API_KEY_MAIN
SESSION_VAR[main]=METAMCP_SESSION_MAIN
DESC[main]="rog (LAN macvlan-IP)"

# desktop (placeholder)
# HOST[desktop]=127.0.0.1
# PORT[desktop]=12008
# TOKEN_VAR[desktop]=METAMCP_API_KEY_DESKTOP
# SESSION_VAR[desktop]=METAMCP_SESSION_DESKTOP
# DESC[desktop]="Local dev"

DEFAULT_PROFILE=internal

# ─── Subcommands ───────────────────────────────────────────
ACTION="${1:-$DEFAULT_PROFILE}"

case "$ACTION" in
  list)
    echo "Available MetaMCP profiles:"
    for p in "${!HOST[@]}"; do
      tok_var="${TOKEN_VAR[$p]}"
      tok_val="${!tok_var:-}"
      tok_state="missing"
      [[ -n "$tok_val" ]] && tok_state="set"
      ses_var="${SESSION_VAR[$p]}"
      ses_val="${!ses_var:-}"
      ses_state="missing"
      [[ -n "$ses_val" ]] && ses_state="set"
      printf "  %-10s %s:%s   key:%s session:%s   %s\n" \
        "$p" "${HOST[$p]}" "${PORT[$p]}" "$tok_state" "$ses_state" "${DESC[$p]}"
    done
    exit 0
    ;;

  status)
    if [[ -n "${META_PROFILE:-}" ]]; then
      echo "Current: $META_PROFILE  ($META_URL)"
      [[ -n "$META_API_KEY" ]] && echo "  API key: set" || echo "  API key: missing"
      [[ -n "$META_SESSION" ]] && echo "  Session: set" || echo "  Session: missing"
    else
      echo "No profile active. Run: source <($0 <profile>)"
    fi
    exit 0
    ;;
esac

# ─── Activate Profile ──────────────────────────────────────
PROFILE="$ACTION"

if [[ -z "${HOST[$PROFILE]:-}" ]]; then
  echo "ERROR: unknown profile '$PROFILE'" >&2
  echo "Available: ${!HOST[*]}" >&2
  exit 1
fi

H="${HOST[$PROFILE]}"
P="${PORT[$PROFILE]}"
TOKEN_VAR_NAME="${TOKEN_VAR[$PROFILE]}"
SESSION_VAR_NAME="${SESSION_VAR[$PROFILE]}"
TOKEN="${!TOKEN_VAR_NAME:-}"
SESSION="${!SESSION_VAR_NAME:-}"

if [[ -z "$TOKEN" ]]; then
  echo "WARN: env-var \$$TOKEN_VAR_NAME is empty (need API key for endpoint calls)" >&2
fi

if [[ -z "$SESSION" ]]; then
  echo "WARN: env-var \$$SESSION_VAR_NAME is empty (need session cookie for admin API)" >&2
fi

# Output (eval-able by `source`)
cat <<EOF
export META_PROFILE=$PROFILE
export META_HOST=$H
export META_PORT=$P
export META_URL=http://$H:$P
export META_API_KEY='$TOKEN'
export META_SESSION='$SESSION'
EOF
