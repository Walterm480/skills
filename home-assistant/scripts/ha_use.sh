#!/bin/bash
# HA Profile Switcher
# Usage:
#   source <(./ha_use.sh <alias>)            # Activate profile (set env vars)
#   ./ha_use.sh list                         # List all profiles
#   ./ha_use.sh status                       # Show current
#   ./ha_use.sh exec <alias> <command...>    # One-shot with profile (no env-pollution)

# === PROFILES ===
# Edit this block when adding/removing HA instances.
# For each profile define HA_HOST, HA_PORT, TOKEN_VAR (name of env-var holding the token),
# and optionally SSH parameters.

declare -A HA_HOST  HA_PORT  TOKEN_VAR  SSH_USER  SSH_KEY  CONFIG_DIR  LOCATION

# --- mac (default) ---
HA_HOST[mac]='192.168.80.102'
HA_PORT[mac]='8123'
TOKEN_VAR[mac]='HA_TOKEN_MAC'
SSH_USER[mac]='vitali'
SSH_KEY[mac]='~/.ssh/id_vllm_to_mac'
CONFIG_DIR[mac]='/Users/vitali/homeassistant'
LOCATION[mac]='Walter Wohnung'

# --- weitere Profile (auskommentiert; bei Bedarf aktivieren) ---
# HA_HOST[pi]='192.168.80.50'
# HA_PORT[pi]='8123'
# TOKEN_VAR[pi]='HA_TOKEN_PI'
# LOCATION[pi]='Test Pi'

# HA_HOST[buero]='10.0.30.15'
# HA_PORT[buero]='8123'
# TOKEN_VAR[buero]='HA_TOKEN_BUERO'
# LOCATION[buero]='Büro'

DEFAULT_ALIAS='mac'
# === END PROFILES ===

cmd="${1:-}"

case "$cmd" in
  list)
    printf '%-12s %-18s %-6s %-25s %s\n' Alias HA_HOST PORT Standort SSH
    printf '%-12s %-18s %-6s %-25s %s\n' ---- ------- ---- -------- ---
    for k in "${!HA_HOST[@]}"; do
      ssh=""
      [[ -n "${SSH_USER[$k]:-}" ]] && ssh="${SSH_USER[$k]}@${HA_HOST[$k]}"
      printf '%-12s %-18s %-6s %-25s %s\n' "$k" "${HA_HOST[$k]}" "${HA_PORT[$k]}" "${LOCATION[$k]:-}" "$ssh"
    done
    [[ -n "$DEFAULT_ALIAS" ]] && echo "" && echo "Default: $DEFAULT_ALIAS"
    ;;

  status)
    if [[ -n "${HA_PROFILE:-}" ]]; then
      echo "Active profile: $HA_PROFILE"
      echo "  HA_URL  = $HA_URL"
      if [[ -n "${HA_TOKEN:-}" ]]; then
        echo "  HA_TOKEN = ${HA_TOKEN:0:8}... (set)"
      else
        echo "  HA_TOKEN = MISSING"
      fi
      [[ -n "${HA_SSH_USER:-}" ]] && echo "  SSH     = $HA_SSH_USER@$HA_HOST  (key: $HA_SSH_KEY)"
    else
      echo "No profile active. Use: source <($0 <alias>)"
    fi
    ;;

  exec)
    shift
    alias="${1:?missing alias}"
    shift
    eval "$($0 $alias)"
    "$@"
    ;;

  '' | -h | --help)
    echo "Usage: source <($0 <alias>)     # activate profile"
    echo "       $0 list                  # list profiles"
    echo "       $0 status                # show active profile"
    echo "       $0 exec <alias> CMD      # run CMD with profile, no env pollution"
    echo ""
    echo "Profiles: ${!HA_HOST[@]}"
    ;;

  *)
    alias="$cmd"
    if [[ -z "${HA_HOST[$alias]:-}" ]]; then
      echo "# ERROR: unknown profile '$alias'. Available: ${!HA_HOST[@]}" >&2
      exit 1
    fi
    token_var="${TOKEN_VAR[$alias]}"
    token_val="${!token_var:-}"
    if [[ -z "$token_val" ]]; then
      echo "# WARNING: token env-var '$token_var' not set. Set it via: export $token_var='<your token>'" >&2
    fi
    echo "export HA_PROFILE=$alias"
    echo "export HA_HOST=${HA_HOST[$alias]}"
    echo "export HA_PORT=${HA_PORT[$alias]}"
    echo "export HA_URL=http://${HA_HOST[$alias]}:${HA_PORT[$alias]}"
    echo "export HA_TOKEN=${token_val}"
    [[ -n "${SSH_USER[$alias]:-}" ]]   && echo "export HA_SSH_USER=${SSH_USER[$alias]}"
    [[ -n "${SSH_KEY[$alias]:-}" ]]    && echo "export HA_SSH_KEY=${SSH_KEY[$alias]}"
    [[ -n "${CONFIG_DIR[$alias]:-}" ]] && echo "export HA_CONFIG_DIR=${CONFIG_DIR[$alias]}"
    [[ -n "${LOCATION[$alias]:-}" ]]   && echo "# location: ${LOCATION[$alias]}"
    ;;
esac
