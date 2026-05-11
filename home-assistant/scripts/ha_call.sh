#!/bin/bash
# Universeller HA REST-API Caller
# Usage:
#   ha_call.sh GET /api/states
#   ha_call.sh GET /api/states/light.wohnzimmer
#   ha_call.sh POST /api/services/light/turn_on '{"entity_id":"light.wohnzimmer"}'
#   ha_call.sh POST /api/template '{"template":"{{ states(\"sensor.temp\") }}"}'

set -e
: "${HA_TOKEN:?env HA_TOKEN required}"
: "${HA_HOST:=192.168.80.102}"
: "${HA_PORT:=8123}"

METHOD="${1:-GET}"
PATH_="${2:?path required (e.g. /api/states)}"
DATA="${3:-}"

CURL=(
  curl -sS
  -H "Authorization: Bearer $HA_TOKEN"
  -H "Content-Type: application/json"
  -X "$METHOD"
  "http://${HA_HOST}:${HA_PORT}${PATH_}"
)

if [ -n "$DATA" ]; then
  CURL+=(-d "$DATA")
fi

"${CURL[@]}"
echo
