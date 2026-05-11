# MetaMCP Profile — Multi-Instance Registry

**Single source of truth.** Bei Aenderungen NUR HIER aktualisieren.

## Aktuelle Profile

| Alias | HOST | PORT | API-Key-Env | Session-Cookie-Env | Wofuer |
|-------|------|------|-------------|--------------------|---------|
| **internal** ⭐ default | metamcp | 12008 | METAMCP_API_KEY_MAIN | METAMCP_SESSION_MAIN | red/hermes containers (DNS via traefik_net) |
| **main** | 192.168.80.207 | 12008 | METAMCP_API_KEY_MAIN | METAMCP_SESSION_MAIN | LAN-Clients (macvlan-IP) |

**WICHTIG fuer red/hermes**: nutze `internal` (DNS-Name `metamcp`).  
- Die macvlan-IP (192.168.80.207) ist vom rog-Host UND von Bridge-Containern wie red NICHT direkt erreichbar.  
- Ueber Container-DNS via shared `traefik_net` geht's: `http://metamcp:12008`.

Weitere Profile (in `scripts/meta_use.sh` PROFILES-Block aktivieren):
- `desktop` — geplant fuer lokale Dev-Instanz
- `cloud` — geplant fuer cloud-deploy

## Profil aktivieren

```bash
source <(scripts/meta_use.sh main)
scripts/meta_use.sh list
scripts/meta_use.sh status
```

Nach `source` sind diese env-vars gesetzt:

```bash
META_PROFILE=<alias>
META_HOST=<ip>
META_PORT=12008
META_URL=http://${META_HOST}:${META_PORT}
META_API_KEY=<sk_mt_...>          # fuer endpoint-calls (Bearer-Token)
META_SESSION=<better-auth.session_token=...>   # fuer admin-tRPC-API
```

## Auth-Modi

MetaMCP hat ZWEI getrennte Auth-Wege:

### 1. **API-Key** (`sk_mt_...`) — fuer Endpoint-Nutzung
Generiert in der UI unter **API Keys**. Beginnt mit `sk_mt_`. Wird im Header `Authorization: Bearer sk_mt_xxx` mitgeschickt.
**Nur einmal sichtbar bei Erstellung — sofort kopieren!**

Verwendung:
- MCP-Clients gegen Endpoints (Cursor, Claude Desktop, beliebige clients)
- Keine Admin-Rechte (nur Endpoint-Tool-Calls)

### 2. **Session-Cookie** (`better-auth.session_token=...`) — fuer Admin-API
Aus Browser-DevTools nach Login extrahieren:
1. Login auf `http://${META_HOST}:${META_PORT}/`
2. DevTools → Application → Cookies → `better-auth.session_token` kopieren
3. In env: `export METAMCP_SESSION_MAIN='better-auth.session_token=eyJh...'`

Verwendung:
- Admin-Operations (Server CRUD, Namespace CRUD, Endpoint CRUD)
- via `metamcp-admin-mcp` (das wraps die tRPC-Calls)
- direkt via curl mit `-b "$META_SESSION"` (Cookie-Header)

## Token-Storage Pattern

```bash
# In red's .env (oder docker-compose env):
METAMCP_API_KEY_MAIN="sk_mt_..."
METAMCP_SESSION_MAIN="better-auth.session_token=..."

# scripts/meta_use.sh resolved diese ueber TOKEN_VAR und SESSION_VAR.
```

NIEMALS Tokens im Skill committen.

## Session-Cookie aktualisieren

Session-Cookies haben Ablaufdatum (7 Tage default). Wenn Admin-API plotzlich 401 gibt:
1. Im Browser einloggen, neuen Cookie kopieren
2. `export METAMCP_SESSION_MAIN='better-auth.session_token=NEU...'`

Alternativ: dauerhaftes Login mit OIDC oder gar keine Sessions (nur API-Keys + GUI).

## Cluster-Aspekte

MetaMCP ist standalone (single-node). Bei mehreren Standorten/teams: separate Instanzen mit eigenen Profilen.

Migration zwischen Instanzen via:
- `metamcp-admin-mcp` cross-instance compare/clone
- Oder UI-Export/Import (JSON-Bulk-import)

## Quick Sanity Check

```bash
source <(scripts/meta_use.sh main)
curl -sk -m 5 -o /dev/null -w "health: %{http_code}\n" $META_URL/api/health
# erwartet: 200 (oder 307 von /, dann manuell zu /api/health)
```
