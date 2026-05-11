# Admin-API: tRPC + metamcp-admin-mcp

MetaMCP hat **keine traditionelle REST-Admin-API**, sondern intern **tRPC**. Es gibt zwei Wege:

| Methode | Wofuer |
|---------|--------|
| **`metamcp-admin-mcp`** (separater MCP-Server) | Programmatic Verwaltung von einem MCP-Client (Cursor, Claude, red) |
| **Direkter tRPC-curl** | Quick scripts, debugging |

## Methode 1: metamcp-admin-mcp

Externes MCP-Tool, das die tRPC-Calls als Tools exponiert. **Empfohlen** fuer Daily-Operations.

### Installation

```bash
scripts/meta_admin_setup.sh
```

Was das macht (im Detail):

```bash
# Holt das Repo (NPM-package falls vorhanden, sonst git clone)
git clone https://github.com/danielrosehill/MetaMCP-Admin-MCP.git ~/mcp/metamcp-admin
cd ~/mcp/metamcp-admin
npm install
npm run build
```

### Konfiguration als MCP-Server

In Cursor / Claude Desktop / red openclaw.json:

```json
{
  "mcpServers": {
    "metamcp-admin": {
      "command": "node",
      "args": ["/home/user/mcp/metamcp-admin/dist/index.js"],
      "env": {
        "METAMCP_URL": "http://192.168.80.207:12008",
        "METAMCP_SESSION_TOKEN": "better-auth.session_token=eyJh..."
      }
    }
  }
}
```

### Verfuegbare Tools (metamcp-admin-mcp)

| Tool | Wofuer |
|------|--------|
| `list_servers` | Alle MCP-Servers |
| `get_server` | Server-Details |
| `create_server` | Neuen MCP-Server anlegen |
| `update_server` | Server aendern |
| `delete_server` | Server entfernen |
| `list_namespaces` | Alle Namespaces |
| `get_namespace` | Namespace-Details (inkl. tools, middleware) |
| `create_namespace` | Neuen Namespace |
| `update_namespace` | Namespace aendern |
| `delete_namespace` | Namespace entfernen |
| `list_endpoints` | Alle Endpoints |
| `get_endpoint` | Endpoint-Details |
| `create_endpoint` | Endpoint publish |
| `update_endpoint` | Endpoint aendern |
| `delete_endpoint` | Endpoint unpublish |
| `list_api_keys` | Alle API-Keys |
| `create_api_key` | Neuen API-Key |
| `revoke_api_key` | Key revoken |
| `list_users` | Alle Org-User |
| `get_user` | User-Details |
| `health_check` | Verbindungstest |

(Tool-Liste ist abhaengig von Version, immer mit `list_tools` checken)

## Methode 2: Direkter tRPC via curl

MetaMCP-tRPC liegt unter `/api/trpc/<router>.<procedure>`. Auth via Session-Cookie.

### Voraussetzungen

```bash
source <(scripts/meta_use.sh main)
# braucht $META_URL und $META_SESSION
```

### tRPC-Format

GET-Calls (read-only):
```bash
curl -sk -b "$META_SESSION" \
  "${META_URL}/api/trpc/<router>.<procedure>?input=$(echo '{}' | jq -sRr @uri)"
```

POST-Calls (mutations):
```bash
curl -sk -X POST -b "$META_SESSION" \
  "${META_URL}/api/trpc/<router>.<procedure>" \
  -H "Content-Type: application/json" \
  -d '{"input": {"key": "value"}}'
```

Response wrapped in tRPC-envelope:
```json
{
  "result": {
    "data": { /* actual response */ }
  }
}
```

Per `jq`:
```bash
curl ... | jq '.result.data'
```

### Wichtige Endpoints (tRPC)

| Procedure | Wofuer |
|-----------|--------|
| `frontend.mcpServers.list` | List alle MCP-Servers |
| `frontend.mcpServers.get` | Server-Details |
| `frontend.mcpServers.create` | Server anlegen |
| `frontend.mcpServers.update` | Server aendern |
| `frontend.mcpServers.delete` | Server loeschen |
| `frontend.namespaces.list` | List Namespaces |
| `frontend.namespaces.create` | Namespace anlegen |
| `frontend.endpoints.list` | List Endpoints |
| `frontend.endpoints.create` | Endpoint anlegen |
| `frontend.apiKeys.list` | List API-Keys |
| `frontend.apiKeys.create` | API-Key generieren |

### Beispiele

#### Liste aller Servers
```bash
curl -sk -X POST -b "$META_SESSION" \
  "${META_URL}/api/trpc/frontend.mcpServers.list" \
  -H "Content-Type: application/json" \
  -d '{}' | jq '.result.data'
```

#### Server anlegen (STDIO hackernews)
```bash
curl -sk -X POST -b "$META_SESSION" \
  "${META_URL}/api/trpc/frontend.mcpServers.create" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "hackernews",
    "type": "STDIO",
    "command": "uvx",
    "args": "mcp-hn",
    "accessScope": "private"
  }' | jq .
```

#### Namespace mit zwei Servers
```bash
curl -sk -X POST -b "$META_SESSION" \
  "${META_URL}/api/trpc/frontend.namespaces.create" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "news-research",
    "description": "News + research tools",
    "serverIds": ["<server1-uuid>", "<server2-uuid>"],
    "accessScope": "private"
  }' | jq .
```

#### Endpoint anlegen
```bash
curl -sk -X POST -b "$META_SESSION" \
  "${META_URL}/api/trpc/frontend.endpoints.create" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "news-endpoint",
    "namespaceId": "<namespace-uuid>",
    "auth": "API_KEY",
    "accessScope": "private"
  }' | jq .
```

#### API-Key generieren
```bash
curl -sk -X POST -b "$META_SESSION" \
  "${META_URL}/api/trpc/frontend.apiKeys.create" \
  -H "Content-Type: application/json" \
  -d '{
    "name": "cursor-key",
    "endpointIds": ["<endpoint-uuid>"]
  }' | jq '.result.data.apiKey'
```

ACHTUNG: `apiKey` (sk_mt_...) ist nur im Response sichtbar, NICHT spaeter abrufbar!

### tRPC-Discovery

Welche Procedures gibt es? Zwei Wege:

1. **Browser-DevTools** beim Klicken in der UI → Network-Tab → `/api/trpc/...` Calls anschauen
2. **Source-Code** im GitHub-Repo: `apps/backend/src/trpc/routers/`

## Methode 3: GUI (Standard fuer Erst-Setup)

Browser auf `http://${META_HOST}:${META_PORT}/`:

| Bereich | Wofuer |
|---------|--------|
| **MCP Servers** | Server CRUD |
| **Namespaces** | Namespace CRUD + Tool-Toggling + Middleware |
| **Endpoints** | Endpoint CRUD + Auth |
| **API Keys** | Key Management |
| **Inspector** | Live-Test eines Servers / Namespace |
| **Logs** | Container-Logs anzeigen |
| **App Store** | One-click MCP-Server Install |
| **Settings** | Org-Settings, OIDC-Config |

## Empfehlung

| Aufgabe | Tool |
|---------|------|
| Erst-Setup, Visualisierung | **GUI** |
| Programmatic Operations vom Bot | **metamcp-admin-mcp** |
| One-shot scripting | **direct curl** |
| Bulk-Migration zwischen Instances | **JSON Export/Import** in GUI ODER metamcp-admin-mcp |
