#!/bin/bash
# Schnelle Übersicht über HA-State
# Usage:
#   ha_explore.sh                # Top-level summary
#   ha_explore.sh light          # Alle lights
#   ha_explore.sh sensor temp    # Alle sensors mit "temp" im namen

set -e
: "${HA_TOKEN:?env HA_TOKEN required}"
: "${HA_HOST:=192.168.80.102}"
: "${HA_PORT:=8123}"

DOMAIN="${1:-}"
FILTER="${2:-}"

if [ -z "$DOMAIN" ]; then
  # Summary nach Domain
  curl -sH "Authorization: Bearer $HA_TOKEN" \
    "http://${HA_HOST}:${HA_PORT}/api/states" | \
  jq -r '
    [.[] | .entity_id | split(".")[0]] |
    group_by(.) | map({domain: .[0], count: length}) |
    sort_by(-.count) |
    .[] | "\(.count|tostring|@text)\t\(.domain)"' | column -t -s$'\t'
  echo
  echo "Use: $0 <domain> [filter]   for details"
elif [ -z "$FILTER" ]; then
  # Alle in einer domain
  curl -sH "Authorization: Bearer $HA_TOKEN" \
    "http://${HA_HOST}:${HA_PORT}/api/states" | \
  jq -r --arg d "$DOMAIN" '
    .[] | select(.entity_id | startswith($d + ".")) |
    "\(.entity_id) | \(.state) | \(.attributes.friendly_name // "")"' | column -t -s'|'
else
  # Domain + Filter
  curl -sH "Authorization: Bearer $HA_TOKEN" \
    "http://${HA_HOST}:${HA_PORT}/api/states" | \
  jq -r --arg d "$DOMAIN" --arg f "$FILTER" '
    .[] | select(.entity_id | startswith($d + ".")) |
    select(.entity_id + " " + (.attributes.friendly_name // "") | ascii_downcase | contains($f | ascii_downcase)) |
    "\(.entity_id) | \(.state) | \(.attributes.friendly_name // "")"' | column -t -s'|'
fi
