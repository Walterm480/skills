# Helper-Scripts in Skills — Templates

Helper-scripts machen einen Skill **operationsfertig** — der Agent ruft sie statt langer curl-Strings.

## Bash-Pattern (REST-API Wrapper)

`scripts/<skill>_call.sh`:

```bash
#!/bin/bash
# Universal REST-API Caller
# Usage:
#   ./call.sh GET /api/states
#   ./call.sh POST /api/services/light/turn_on '{"entity_id":"light.x"}'

set -e
: "${API_TOKEN:?env API_TOKEN required}"
: "${API_URL:?env API_URL required}"

METHOD="${1:-GET}"
PATH_="${2:?path required (e.g. /api/states)}"
DATA="${3:-}"

CURL=(
  curl -sS
  -H "Authorization: Bearer $API_TOKEN"
  -H "Content-Type: application/json"
  -X "$METHOD"
  "${API_URL}${PATH_}"
)

[ -n "$DATA" ] && CURL+=(-d "$DATA")

"${CURL[@]}"
echo
```

## Python-Pattern (komplexere Logik)

`scripts/<skill>_action.py`:

```python
#!/usr/bin/env python3
"""<beschreibung was script tut>

Usage:
  X_TOKEN=xxx python3 action.py <args>
"""
import json, os, sys, urllib.request

HOST = os.environ.get("X_HOST", "default-host")
PORT = int(os.environ.get("X_PORT", "8123"))
TOKEN = os.environ.get("X_TOKEN")
if not TOKEN:
    sys.stderr.write("ERROR: X_TOKEN env var required\n")
    sys.exit(2)


def call(method, path, body=None):
    url = f"http://{HOST}:{PORT}{path}"
    data = json.dumps(body).encode() if body else None
    req = urllib.request.Request(
        url, data=data, method=method,
        headers={"Authorization": f"Bearer {TOKEN}",
                 "Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=15) as r:
        return r.status, r.read().decode()


def main():
    if len(sys.argv) < 2:
        sys.stderr.write(f"usage: {sys.argv[0]} <command>\n"); sys.exit(2)
    # ... command-handling
    pass


if __name__ == "__main__":
    main()
```

## Python-Pattern (WebSocket / Long-running)

```python
#!/usr/bin/env python3
import asyncio, json, os, sys

try:
    import websockets
except ImportError:
    sys.stderr.write("install: pip install websockets\n")
    sys.exit(2)

HOST = os.environ.get("X_HOST", "...")
TOKEN = os.environ.get("X_TOKEN") or sys.exit("ERROR: X_TOKEN env var required")
URI = f"ws://{HOST}:8123/api/websocket"


async def run(commands):
    async with websockets.connect(URI) as ws:
        await ws.recv()
        await ws.send(json.dumps({"type": "auth", "access_token": TOKEN}))
        await ws.recv()
        for i, cmd in enumerate(commands, start=1):
            cmd["id"] = i
            await ws.send(json.dumps(cmd))
            print(json.loads(await ws.recv()))


if __name__ == "__main__":
    cmds = [json.loads(a) for a in sys.argv[1:]] if len(sys.argv) > 1 \
           else [json.loads(line) for line in sys.stdin if line.strip()]
    asyncio.run(run(cmds))
```

## Required dependencies

- **bash + curl + jq**: standard, immer da
- **Python urllib.request**: standard library, immer da, KEIN extra install
- **Python websockets**: nicht standard, prüfen / requirements
- **`pip install`** im Container schwierig (besonders bei NOINTERNET) — bevorzuge urllib + curl

## Conventions

| Aspect | Convention |
|--------|------------|
| Shebang | `#!/bin/bash` oder `#!/usr/bin/env python3` |
| Strict mode bash | `set -e` (oder `set -euo pipefail` für robust) |
| Required env-vars | Check via `: "${VAR:?error message}"` (bash) oder `os.environ.get(...) or sys.exit(...)` |
| Defaults | `${VAR:-default}` |
| Help on `--help` oder kein arg | Always |
| Output | json wenn maschinen-lesbar, plain wenn human |
| Exit codes | 0=success, 1=user-error, 2=missing-env, 3=upstream-fail |
| Permissions | `chmod +x scripts/*.sh scripts/*.py` |

## Validation/Safety vor destructive operations

```bash
# Nutzbar in scripts:
preflight() {
  # 1. Connection prüfen
  curl -sf -o /dev/null --max-time 5 -H "Authorization: Bearer $TOKEN" \
    "$URL/api/" || { echo "API not reachable"; exit 3; }
  
  # 2. Resource existiert?
  RESPONSE=$(curl -sf -H "Authorization: Bearer $TOKEN" "$URL/api/states/$ENTITY")
  [ -n "$RESPONSE" ] || { echo "entity $ENTITY not found"; exit 1; }
}
preflight
# ... destructive operation
```

## Logging im Container

```bash
log() { echo "[$(date '+%H:%M:%S')] $*" >&2; }

log "Starting operation X"
# ... do thing
log "Completed: $RESULT"
```

Kein Log-File (skills sollen ephemeral sein) — auf stderr schreiben damit caller sieht.

## Idempotency

Scripts möglichst idempotent machen:

```bash
# Check-Then-Set Pattern:
current=$(curl -sH "Auth: Bearer $TOKEN" $URL/api/states/$ENTITY | jq -r .state)
if [ "$current" = "$WANTED" ]; then
  log "already $WANTED — nothing to do"
  exit 0
fi
# ... change state
```

## Beispiele aus echten Skills

- `home-assistant/scripts/ha_call.sh` — Universal REST caller
- `home-assistant/scripts/ha_explore.sh` — Filter-bare Übersicht
- `home-assistant/scripts/ha_use.sh` — Profile-Switcher (multi-instance)
- `home-assistant/scripts/ha_create_automation.py` — YAML/JSON → Automation + reload
