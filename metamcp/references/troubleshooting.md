# MetaMCP Troubleshooting

## Diagnose-Reihenfolge

```bash
source <(scripts/meta_use.sh main)

# 1. MetaMCP erreichbar?
curl -sk -m 5 -o /dev/null -w "health: %{http_code}\n" $META_URL/api/health

# 2. Container-Status
ssh walter@$META_HOST "docker ps --filter name=metamcp"

# 3. Logs ansehen
ssh walter@$META_HOST "docker logs --tail 100 metamcp"
ssh walter@$META_HOST "docker logs --tail 50 metamcp-db"

# 4. Endpoint reagiert?
scripts/meta_call.sh /metamcp/<endpoint>/api/openapi.json
```

## Error-Katalog

### Connection Refused / Timeout

**Cause**: MetaMCP-Container down oder nicht erreichbar.

**Fix**:
```bash
ssh walter@$META_HOST "docker ps -a | grep metamcp"
# Falls "Exited":
ssh walter@$META_HOST "docker logs metamcp"
ssh walter@$META_HOST "docker compose -f /opt/metamcp/docker-compose.yml up -d"
```

Falls erreichbar aber timeout: **Firewall** (port 12008 blockiert?).

### 401 Unauthorized

| Bei Endpoint-Calls | Bei Admin-API |
|--------------------|----------------|
| API-Key fehlt oder falsch | Session-Cookie expired |
| **Fix**: Header `Authorization: Bearer sk_mt_xxx` pruefen | **Fix**: Browser → DevTools → Cookies → neuen Token kopieren |

### 403 Forbidden

API-Key existiert aber ist nicht fuer den angesprochenen Endpoint authorisiert.

**Fix**: UI → API Keys → <name> → Endpoints → Endpoint hinzufuegen.

### 404 Endpoint Not Found

**Cause**: Endpoint-Name (slug) falsch.

**Fix**:
```bash
# Welche Endpoints gibt es?
curl -sk -X POST -b "$META_SESSION" \
  "${META_URL}/api/trpc/frontend.endpoints.list" \
  -H "Content-Type: application/json" -d '{}' | jq '.result.data[].name'
```

### 429 Too Many Requests

Rate-Limit ueberschritten.

**Fix**: 
- Warten oder
- UI → Endpoints → <name> → Rate-Limit erhoehen

### 500 Internal Server Error

**Cause**: MCP-Server im Namespace failed beim Tool-Call.

**Fix**:
```bash
# Server-Logs checken
ssh walter@$META_HOST "docker logs metamcp 2>&1 | grep -i 'error\|fail' | tail -50"

# Inspector im UI nutzen → Server direkt testen
```

Häufige Sub-Causes:
- STDIO command nicht gefunden (`uvx`, `npx` fehlt im Container)
- env-var fehlt (z.B. GITHUB_TOKEN)
- Server crashed (process exited)

### Tool nicht gefunden / leere Tool-Liste

**Cause 1**: Server im Namespace deaktiviert
- **Fix**: UI → Namespace → Servers → enable

**Cause 2**: Tool im Namespace deaktiviert
- **Fix**: UI → Namespace → Tools → toggle on
- ODER: "Filter inactive tools" Middleware deaktivieren

**Cause 3**: Server failed initial connection (STDIO command-error)
- **Fix**: Container-Logs anschauen (`docker logs metamcp`)

**Cause 4**: Tool-Prefix vergessen
- Tools heissen `<server>__<tool>`, nicht nur `<tool>`!

### STDIO-Server startet nicht

**Cause**: Command nicht im PATH des Containers.

**Fix**:
```bash
# Im Container nachsehen welche tools verfuegbar
ssh walter@$META_HOST "docker exec metamcp which uvx npx node python3"
```

Falls `command not found`:
- Custom-Image bauen mit zusaetzlichen Tools (siehe `mcp-servers.md`)

### Container restartet alle paar Sekunden

```bash
ssh walter@$META_HOST "docker logs metamcp 2>&1 | tail -100"
```

Häufig:
- DB-Connection failed → `docker logs metamcp-db` checken
- Port-Conflict → `netstat -tlnp | grep 12008`
- env-vars fehlen → docker-compose.yml checken

### DB-Probleme

```bash
ssh walter@$META_HOST "docker logs --tail 50 metamcp-db"
ssh walter@$META_HOST "docker exec metamcp-db pg_isready -U metamcp"
```

Wenn DB corrupted: Volume-Backup zurueckspielen oder fresh init (verliert alle Configs!).

### OAuth-Flow failed

Cause-Liste:
- Endpoint nicht auf OAuth konfiguriert
- Client kann `/.well-known/...` nicht erreichen (Firewall, CORS)
- redirect_uri mismatch

**Fix**:
```bash
# Test discovery
curl -sk $META_URL/metamcp/<endpoint>/.well-known/oauth-authorization-server | jq .
```

### Permission Denied bei Server-Access

Server ist `private` und User ist nicht Ersteller.

**Fix**: UI → MCP Servers → <name> → Settings → Access Scope auf `public`.

### Inspector zeigt keine Tools

- Server-Status checken (UI → MCP Servers → <name> → Status)
- Server neu connecten (Toggle disable/enable)
- Container neustarten: `docker restart metamcp`

### "Authentication required" Loop in Browser

Cookie-Session abgelaufen oder Cookie kaputt.

**Fix**:
- Browser-Cookies fuer Domain loeschen
- Neu einloggen

### Slow Tool-Listing

Wenn Namespace 200+ Tools hat:
- LLM-Context wird gross → Performance schlecht
- **Fix**: Namespace splitten oder Tool-Toggling + Filter-Middleware

### MetaMCP Update brach Endpoints

**Fix**:
```bash
# Vorheriges Image
ssh walter@$META_HOST "docker compose -f /opt/metamcp/docker-compose.yml down"

# In docker-compose.yml: image: ghcr.io/metatool-ai/metamcp:<previous-version>
# Dann:
ssh walter@$META_HOST "docker compose -f /opt/metamcp/docker-compose.yml up -d"
```

DB-Migrations sollten kompatibel sein (PostgreSQL Schema), aber bei Major-Updates ggf. Backup einspielen.

## Logs sammeln fuer Bug-Reports

```bash
ssh walter@$META_HOST <<'EOF'
mkdir -p /tmp/metamcp-debug
docker logs metamcp > /tmp/metamcp-debug/app.log 2>&1
docker logs metamcp-db > /tmp/metamcp-debug/db.log 2>&1
docker inspect metamcp > /tmp/metamcp-debug/inspect.json
docker exec metamcp env > /tmp/metamcp-debug/env.txt 2>&1
tar -czf /tmp/metamcp-debug.tgz -C /tmp metamcp-debug
EOF

scp walter@$META_HOST:/tmp/metamcp-debug.tgz .
```

## Performance-Tips

| Issue | Fix |
|-------|-----|
| Hohe LLM-Context-Kosten | Tool-Toggling + Filter inactive middleware |
| Slow STDIO-Server-Start | Server vor-warmen via dummy-Tool-call beim Container-Start |
| Memory-Leak | Container alle 24h neustarten via cron |
| DB groesser als noetig | Audit-Logs deaktivieren in env-vars (falls vorhanden) |

## Wann Inspector benutzen?

Im UI unter **Inspector**:
- Server reagiert nicht im Endpoint? → einzeln im Inspector testen
- Tool fehlt? → Inspector zeigt rohe Tool-Liste
- Tool-Argumente falsch? → Inspector erlaubt JSON-Eingabe + zeigt Response

## Bei "alles tot"

```bash
# Nuclear option - Container neustarten
ssh walter@$META_HOST <<'EOF'
cd /opt/metamcp
docker compose down
docker compose up -d
sleep 5
docker compose ps
EOF
```

DB-Volume bleibt — Configs sind safe.
