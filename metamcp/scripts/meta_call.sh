#!/bin/bash
# Universal MetaMCP endpoint caller
# Usage:
#   ./meta_call.sh /api/health
#   ./meta_call.sh /metamcp/news-endpoint/api/openapi.json
#   ./meta_call.sh POST /metamcp/news-endpoint/api/tools/server__tool '{"limit":5}'
#
# Auto-uses Bearer auth via $META_API_KEY when path starts with /metamcp/.

set -e

[[ -n "${META_URL:-}" ]] || { echo "ERROR: META_URL not set. Run: source <(./meta_use.sh <profile>)" >&2; exit 2; }

# Parse args
if [[ "${1^^}" =~ ^(GET|POST|PUT|DELETE|PATCH)$ ]]; then
  METHOD="${1^^}"
  PATH_="${2:?path required}"
  DATA="${3:-}"
else
  METHOD="GET"
  PATH_="${1:?path required (e.g. /api/health)}"
  DATA="${2:-}"
fi

CURL=(curl -sSk -X "$METHOD")

# Add Bearer token automatically for endpoint calls
if [[ "$PATH_" == /metamcp/* ]] && [[ -n "${META_API_KEY:-}" ]]; then
  CURL+=(-H "Authorization: Bearer $META_API_KEY")
fi

# Add session cookie automatically for tRPC
if [[ "$PATH_" == /api/trpc/* ]] && [[ -n "${META_SESSION:-}" ]]; then
  CURL+=(-b "$META_SESSION")
fi

CURL+=(-H "Accept: application/json, text/event-stream")
CURL+=(-H "Content-Type: application/json")
CURL+=("${META_URL}${PATH_}")

if [[ -n "$DATA" ]]; then
  CURL+=(-d "$DATA")
fi

RESP=$("${CURL[@]}")

# Pretty-print JSON if applicable
if echo "$RESP" | head -c 1 | grep -q '{' && command -v jq >/dev/null 2>&1; then
  echo "$RESP" | jq .
else
  echo "$RESP"
fi
