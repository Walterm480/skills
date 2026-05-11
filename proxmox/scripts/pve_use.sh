#!/bin/bash
# Proxmox Profile Switcher

declare -A HOST PORT TOKEN_VAR SSH_USER SSH_KEY DEFAULT_NODE LOCATION

# === PROFILES ===
# Edit these for your real environment

HOST[main]='TODO-IP-EINTRAGEN'
PORT[main]='8006'
TOKEN_VAR[main]='PVE_TOKEN_MAIN'
SSH_USER[main]='root'
SSH_KEY[main]='~/.ssh/id_pve_main'
DEFAULT_NODE[main]='pve1'
LOCATION[main]='Main Cluster'

# Beispiele für weitere Profile:
# HOST[test]='192.168.x.y'
# PORT[test]='8006'
# TOKEN_VAR[test]='PVE_TOKEN_TEST'
# SSH_USER[test]='root'
# SSH_KEY[test]='~/.ssh/id_pve_test'
# DEFAULT_NODE[test]='pve-test'
# LOCATION[test]='Test'

DEFAULT_ALIAS='main'
PREFIX='PVE'
# === END PROFILES ===

cmd="${1:-}"

case "$cmd" in
  list)
    printf '%-12s %-22s %-6s %-12s %-25s %s\n' Alias HOST PORT Default-Node Standort SSH
    printf '%-12s %-22s %-6s %-12s %-25s %s\n' ---- ---- ---- ------------ -------- ---
    for k in "${!HOST[@]}"; do
      ssh="${SSH_USER[$k]:-}@${HOST[$k]}"
      printf '%-12s %-22s %-6s %-12s %-25s %s\n' \
        "$k" "${HOST[$k]}" "${PORT[$k]}" "${DEFAULT_NODE[$k]:-}" \
        "${LOCATION[$k]:-}" "$ssh"
    done
    [[ -n "$DEFAULT_ALIAS" ]] && echo "" && echo "Default: $DEFAULT_ALIAS"
    ;;

  status)
    pvar="${PREFIX}_PROFILE"
    if [[ -n "${!pvar:-}" ]]; then
      url_var="${PREFIX}_URL"
      tok_var="${PREFIX}_TOKEN"
      echo "Active profile: ${!pvar}"
      echo "  URL  = ${!url_var}"
      if [[ -n "${!tok_var:-}" ]]; then
        echo "  TOKEN = ${!tok_var:0:30}... (set)"
      else
        echo "  TOKEN = MISSING — set ${TOKEN_VAR[${!pvar}]:-PVE_TOKEN_*} env var"
      fi
      [[ -n "${PVE_SSH_USER:-}" ]] && echo "  SSH  = $PVE_SSH_USER@${PVE_HOST}  (key: $PVE_SSH_KEY)"
      [[ -n "${PVE_DEFAULT_NODE:-}" ]] && echo "  default-node = $PVE_DEFAULT_NODE"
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
    echo "Profiles: ${!HOST[@]}"
    ;;

  *)
    alias="$cmd"
    if [[ -z "${HOST[$alias]:-}" ]]; then
      echo "# ERROR: unknown profile '$alias'. Available: ${!HOST[@]}" >&2
      exit 1
    fi
    token_var="${TOKEN_VAR[$alias]}"
    token_val="${!token_var:-}"
    if [[ -z "$token_val" ]]; then
      echo "# WARNING: env var '$token_var' not set — set it via: export $token_var='USER@REALM!TOKEN=UUID'" >&2
    fi
    echo "export PVE_PROFILE=$alias"
    echo "export PVE_HOST=${HOST[$alias]}"
    echo "export PVE_PORT=${PORT[$alias]}"
    echo "export PVE_URL=https://${HOST[$alias]}:${PORT[$alias]}"
    echo "export PVE_TOKEN='$token_val'"
    echo "export PVE_TOKEN_HEADER='PVEAPIToken=$token_val'"
    [[ -n "${SSH_USER[$alias]:-}" ]]    && echo "export PVE_SSH_USER=${SSH_USER[$alias]}"
    [[ -n "${SSH_KEY[$alias]:-}" ]]     && echo "export PVE_SSH_KEY=${SSH_KEY[$alias]}"
    [[ -n "${DEFAULT_NODE[$alias]:-}" ]] && echo "export PVE_DEFAULT_NODE=${DEFAULT_NODE[$alias]}"
    [[ -n "${LOCATION[$alias]:-}" ]]    && echo "# location: ${LOCATION[$alias]}"
    ;;
esac
