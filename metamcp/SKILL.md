---
name: metamcp
description: Vollumfaengliche Verwaltung und Nutzung von MetaMCP - der MCP-Hub fuer mehrere MCP-Server. Verwende diesen Skill fuer ALLE MetaMCP-Aufgaben - MCP Server hinzufuegen oder konfigurieren (STDIO, SSE, Streamable HTTP), Namespaces erstellen und Tools darin filtern, Endpoints publizieren mit API-Key-Auth oder OAuth, Middleware setzen wie Filter inactive tools, API-Keys erstellen, Clients anbinden (Claude Desktop, Cursor, Open WebUI), Multi-Tenancy mit Public und Private Scopes, Rate-Limiting, Logs und Inspector zum debuggen. Multi-Instance-faehig - Profile in references/hosts.md.
---

# MetaMCP Skill

MetaMCP ist ein **MCP-Aggregator/Orchestrator/Gateway** in einem Docker-Container. Es proxied mehrere MCP-Server unter einer einheitlichen Endpoint-URL und bietet Middleware, Auth, Rate-Limiting und Multi-Tenancy.

## Multi-Instance Workflow

```bash
source <(scripts/meta_use.sh main)        # Haupt-Instance (default)
scripts/meta_use.sh list                  # Profile listen
scripts/meta_use.sh status                # Aktives Profil
```

**Standort-Erkennung:**
- "main MetaMCP" / kein Standort → default-Profil
- "auf test MetaMCP" → test-Profil
- Mehrdeutig → NACHFRAGEN

## Quick Reference - was wo nachlesen

| Aufgabe | Datei |
|---------|-------|
| **Profile / Multi-Instance** | `references/hosts.md` |
| MetaMCP Konzepte (Servers/Namespaces/Endpoints/Middleware) | `references/overview.md` |
| MCP Server hinzufuegen (STDIO/SSE/Streamable HTTP) | `references/mcp-servers.md` |
| Namespaces (gruppieren, tool-prefixing) | `references/namespaces.md` |
| Endpoints (publizieren, transports SSE/HTTP/OpenAPI) | `references/endpoints.md` |
| API-Keys + Auth (Bearer + OAuth + OIDC) | `references/api-keys.md` |
| Client-Integration (Cursor, Claude Desktop, Open WebUI) | `references/client-integration.md` |
| Admin-API via tRPC + metamcp-admin-mcp | `references/admin-api.md` |
| Troubleshooting | `references/troubleshooting.md` |

## Helper-Scripts

| Script | Zweck |
|--------|-------|
| `scripts/meta_use.sh` | Profile-Switcher |
| `scripts/meta_call.sh` | Endpoint-Test (curl gegen /metamcp/<endpoint>/...) |
| `scripts/meta_admin_setup.sh` | metamcp-admin-mcp installieren + konfigurieren (fuer MCP-Client-Verwendung) |

## Drei Wege zur Verwaltung

| Methode | Wofuer | Komplexitaet |
|---------|--------|--------------|
| **GUI** (Web-UI) | Standard CRUD - servers/namespaces/endpoints/keys | einfach |
| **metamcp-admin-mcp** (separater MCP-server) | Programmatic via MCP-Tool-Calls (vom Agent aus) | mittel |
| **direkter tRPC-Call** (curl) | Quick scripts | hoch (auth-cookie noetig) |

Empfehlung: **Erst-Setup via GUI**, danach Daily-Operations via **metamcp-admin-mcp** (besonders wenn red selbst MetaMCP verwaltet).

## Standard Workflow - neuen MCP-Server publizieren

```
1. Server hinzufuegen (STDIO Beispiel: hackernews via uvx)
   GUI: MCP Servers -> Add Server
   oder via metamcp-admin-mcp tool: create_server

2. Namespace erstellen oder existierenden waehlen
   z.B. "news-information"
   Server-Liste enthaelt nun den hackernews-server

3. Tools im Namespace pruefen (filter ggf. unerwuenschte raus)

4. Endpoint anlegen (z.B. "news-endpoint")
   Map zu namespace "news-information"
   Auth: API-Key (oder OAuth)

5. API-Key generieren (sk_mt_...)
   ACHTUNG: nur einmal sichtbar!

6. Client konfigurieren mit
   URL: http://${META_HOST}:${META_PORT}/metamcp/news-endpoint/sse
   Auth: Bearer $API_KEY
```

## Quick API-Test

```bash
source <(scripts/meta_use.sh main)
scripts/meta_call.sh /health         # erwartet 200
scripts/meta_call.sh /metamcp/<endpoint>/api/openapi.json
```

## Diagnose vor Operationen

```bash
# 1. MetaMCP erreichbar?
scripts/meta_call.sh /health

# 2. Welche Endpoints gibt's?
# (UI ansehen: http://${META_HOST}:${META_PORT}/endpoints)

# 3. OpenAPI eines Endpoints anschauen
scripts/meta_call.sh /metamcp/<endpoint>/api/openapi.json
```

## Bei Problemen

- `references/troubleshooting.md` - haeufige Errors
- Logs: `docker logs --tail 50 metamcp` (auf rog)
- Inspector im UI: zum live-debuggen einzelner MCP-Server
- DB-issues: `docker logs metamcp-db`

## Sources

- [MetaMCP Docs](https://docs.metamcp.com/en)
- [MetaMCP GitHub](https://github.com/metatool-ai/metamcp)
- [metamcp-admin-mcp](https://glama.ai/mcp/servers/danielrosehill/MetaMCP-Admin-MCP)
