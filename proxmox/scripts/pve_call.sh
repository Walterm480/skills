#!/bin/bash
# Universal Proxmox REST-API Caller
# Usage:
#   ./pve_call.sh GET /api2/json/version
#   ./pve_call.sh GET /api2/json/cluster/resources?type=vm
#   ./pve_call.sh POST /api2/json/nodes/pve1/qemu/100/status/start
#   ./pve_call.sh POST /api2/json/nodes/pve1/qemu/100/snapshot '{"snapname":"x"}'
#   ./pve_call.sh PUT /api2/json/nodes/pve1/qemu/100/config '{"memory":4096}'
#   ./pve_call.sh DELETE /api2/json/nodes/pve1/qemu/100

set -e

[[ -n "${PVE_URL:-}" ]] || { echo "ERROR: PVE_URL not set. Run: source <(./pve_use.sh <alias>)" >&2; exit 2; }
[[ -n "${PVE_TOKEN_HEADER:-}" ]] || { echo "ERROR: PVE_TOKEN_HEADER not set" >&2; exit 2; }

METHOD="${1:-GET}"
PATH_="${2:?path required (e.g. /api2/json/version)}"
DATA="${3:-}"

CURL=(
  curl -sSk
  -H "Authorization: $PVE_TOKEN_HEADER"
  -H "Content-Type: application/json"
  -X "$METHOD"
  "${PVE_URL}${PATH_}"
)

if [ -n "$DATA" ]; then
  CURL+=(-d "$DATA")
fi

# Execute and pretty-print JSON if response looks like JSON
RESP=$("${CURL[@]}")

if echo "$RESP" | head -c 1 | grep -q '{' && command -v jq >/dev/null 2>&1; then
  echo "$RESP" | jq .
else
  echo "$RESP"
fi
