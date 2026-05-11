# Endpoints in MetaMCP

Endpoints sind die **public-facing URLs**, die einen Namespace fuer MCP-Clients (Cursor, Claude Desktop, etc.) erreichbar machen.

## Was ein Endpoint exponiert

Pro Endpoint kommen **vier URLs** automatisch:

| Transport | URL | Wofuer |
|-----------|-----|--------|
| SSE | `${META_URL}/metamcp/<endpoint>/sse` | Legacy-Clients, Cursor (alte Versionen) |
| Streamable HTTP | `${META_URL}/metamcp/<endpoint>/mcp` | Moderne MCP-Clients (preferred) |
| OpenAPI REST | `${META_URL}/metamcp/<endpoint>/api` | Non-MCP-Clients (Open WebUI, n8n) |
| OpenAPI Schema | `${META_URL}/metamcp/<endpoint>/api/openapi.json` | API-Discovery / SDK-Generation |

`<endpoint>` ist der Endpoint-Name (slug). META_URL ist `http://${META_HOST}:${META_PORT}`.

## Endpoint anlegen

UI: **Endpoints → Create Endpoint**

| Feld | Wert |
|------|------|
| Name | `news-endpoint` (slug-format, nur a-z 0-9 -) |
| Description | "News + Research Tools" |
| Namespace | aus Dropdown |
| Auth | API-Key oder OAuth (siehe unten) |
| Rate-Limit | optional (siehe unten) |
| Access Scope | private / public |

## Auth-Modi pro Endpoint

### 1. **API-Key** (Standard)
Erlaubt einen oder mehrere API-Keys (`sk_mt_*`). Client schickt `Authorization: Bearer sk_mt_xxx`.

### 2. **OAuth** (MCP-Spec 2025-06-18)
Vollstaendiger MCP-OAuth-Flow:
- `/metamcp/<endpoint>/.well-known/oauth-protected-resource`
- `/metamcp/<endpoint>/.well-known/oauth-authorization-server`
- `/oauth/authorize`, `/oauth/token`, `/oauth/register`

Client (z.B. Claude Desktop) registriert sich automatisch und holt sich Token.

### 3. **No Auth** (offen)
NICHT empfohlen ausser fuer pure-LAN-Demos.

## Endpoint testen

```bash
source <(scripts/meta_use.sh main)

# OpenAPI-Schema (zeigt alle aggregated tools)
scripts/meta_call.sh /metamcp/news-endpoint/api/openapi.json

# REST-Tool-Call (single tool via OpenAPI)
curl -sk -X POST "${META_URL}/metamcp/news-endpoint/api/tools/hackernews__get_top_stories" \
     -H "Authorization: Bearer ${META_API_KEY}" \
     -H "Content-Type: application/json" \
     -d '{"limit": 5}'
```

## Streamable HTTP von Hand testen

```bash
# Tools-list
curl -sk -X POST "${META_URL}/metamcp/news-endpoint/mcp" \
     -H "Authorization: Bearer ${META_API_KEY}" \
     -H "Content-Type: application/json" \
     -H "Accept: application/json, text/event-stream" \
     -d '{
       "jsonrpc": "2.0",
       "id": 1,
       "method": "tools/list"
     }'
```

## Rate-Limiting

Zwei Strategien (siehe `references/api-keys.md` fuer Details):

| Typ | Beschreibung |
|-----|--------------|
| **Endpoint Rate-Limit** | Max-Requests pro Endpoint pro Zeitfenster (z.B. 1000 / 1h) |
| **User Rate-Limit** | Pro IP oder API-Key (z.B. 100 / 1m) |

Bei Ueberschreitung: HTTP 429 (Too Many Requests).

## Endpoint URL-Format detailliert

```
http://${META_HOST}:${META_PORT}/metamcp/<endpoint>/{transport}
```

Beispiele (mit `endpoint = news-endpoint`):
- `http://192.168.80.207:12008/metamcp/news-endpoint/sse`
- `http://192.168.80.207:12008/metamcp/news-endpoint/mcp`
- `http://192.168.80.207:12008/metamcp/news-endpoint/api`
- `http://192.168.80.207:12008/metamcp/news-endpoint/api/openapi.json`

## Public vs. Private Endpoints

- **Public** — alle org-User koennen Endpoint sehen + nutzen (mit eigenen API-Keys)
- **Private** — nur Ersteller

## Endpoints listen / debuggen

UI: **Endpoints** → Liste mit Status (active/error), Namespace-Link, Auth-Status

Via tRPC (siehe `references/admin-api.md`):
```bash
curl -sk -X POST -b "$META_SESSION" \
  "${META_URL}/api/trpc/frontend.endpoints.list" \
  -H "Content-Type: application/json" \
  -d '{}' | jq .
```

## Endpoint-Errors

Häufige Fehler:
- **404 endpoint not found** → Endpoint-Name falsch / nicht published
- **401 Unauthorized** → API-Key fehlt oder ungueltig
- **403 Forbidden** → API-Key gueltig aber nicht fuer diesen Endpoint
- **429** → Rate-Limit ueberschritten
- **500** → MCP-Server im Namespace failed (siehe Server-Logs im UI)

## Bulk-Operations

Endpoints koennen via JSON exportiert/importiert werden:
- UI: **Endpoints → Export All** (downloads JSON)
- UI: **Endpoints → Import** (upload JSON)

Praktisch zum Migrieren zwischen MetaMCP-Instances.
