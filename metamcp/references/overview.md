# MetaMCP — Konzepte

## Mental Model

```
┌─────────────────────────────────────────────────────────────────┐
│                       MetaMCP Instance                            │
│                                                                   │
│  ┌──────────────┐                                                 │
│  │ MCP Server 1 │ ─┐                                              │
│  │ (STDIO)      │  │                                              │
│  └──────────────┘  │     ┌──────────────┐    ┌──────────────┐    │
│                    ├────▶│  Namespace   │───▶│   Endpoint   │───▶│ MCP-Client
│  ┌──────────────┐  │     │ (group +     │    │ (public URL  │    │ (Cursor,
│  │ MCP Server 2 │ ─┘     │  middleware) │    │  + auth)     │    │  Claude Desktop,
│  │ (SSE)        │        └──────────────┘    └──────────────┘    │  red, ...)
│  └──────────────┘                                                 │
│                                                                   │
│  ┌──────────────┐                                                 │
│  │ MCP Server 3 │ ─────▶ (Namespace 2) ─▶ (Endpoint 2) ─▶ ...    │
│  │ (HTTP)       │                                                 │
│  └──────────────┘                                                 │
└──────────────────────────────────────────────────────────────────┘
```

## Vier zentrale Konzepte

### 1. **MCP Servers**
Einzelne MCP-Server-Instanzen. Drei Transport-Typen:
- **STDIO** — kommuniziert via stdin/stdout (haeufigster Typ, wird intern geforked)
- **SSE** — Server-Sent Events ueber HTTP
- **STREAMABLE_HTTP** — der neue Standard fuer remote MCP

Ein Server hat: name, type, command/url, args, env-vars, headers, bearerToken.

Servers koennen *private* (nur Ersteller) oder *public* (org-wide) sein.

Details: `references/mcp-servers.md`

### 2. **Namespaces**
Gruppierungen von MCP-Servern in eine logische Einheit. Was MetaMCP DARAUS macht:
- **Tool-Aggregation**: alle Tools aller Server im Namespace zusammen verfügbar
- **Tool-Prefixing**: `{ServerName}__{toolName}` um Konflikte zu vermeiden
- **Tool-Toggling**: einzelne Tools aktivieren/deaktivieren
- **Middleware-Application**: Filter, Transform, Logging pro Namespace

Beispiel:
```
Namespace "dev-tools":
  - filesystem (server)  →  filesystem__read_file
                            filesystem__write_file
  - git-helper (server)  →  git-helper__git_status
                            git-helper__git_commit
```

Details: `references/namespaces.md`

### 3. **Endpoints**
Public-Facing URLs die einen Namespace nach außen fuer MCP-Clients exponieren. Pro Endpoint kommen automatisch 3 URL-Formate:

| Transport | URL |
|-----------|-----|
| SSE | `/metamcp/<endpoint>/sse` |
| Streamable HTTP | `/metamcp/<endpoint>/mcp` |
| OpenAPI (REST) | `/metamcp/<endpoint>/api` |
| OpenAPI Schema | `/metamcp/<endpoint>/api/openapi.json` |

Ein Endpoint hat: name, namespace, auth-config (API-Key oder OAuth), rate-limits.

Details: `references/endpoints.md`

### 4. **Middleware**
Pluggable Request/Response-Transformation auf Namespace-Ebene. Status: "still under active development" (laut Doku).

Built-in Beispiel:
- **Filter inactive tools** — entfernt deaktivierte Tools aus dem List-Response (LLM-Context-Optimierung)

Custom Middleware: planned aber nicht voll-stable.

## Auth-Modi

| Modus | Wofuer |
|-------|--------|
| **API-Key** (`sk_mt_...`) | Standard fuer Endpoint-Calls von MCP-Clients |
| **OAuth** (MCP-Spec 2025-06-18) | Standard MCP-OAuth flow |
| **Session-Cookie** | Browser-UI + Admin-API (better-auth) |
| **OIDC** | Enterprise SSO (env-vars OIDC_CLIENT_ID etc.) |

## Multi-Tenancy

- **Public access scope** — Resources sind sichtbar fuer alle org-User
- **Private access scope** — nur fuer den Ersteller

Anwendung: Server, Namespace, Endpoint, API-Key haben jeweils einen access-scope.

## Rate-Limiting

Zwei Strategien:
- **Endpoint-rate-limit** — total Requests pro Endpoint pro Zeitfenster (503 wenn ueberschritten)
- **User-rate-limit** — pro IP oder Header-basiert

Konfigurierbar pro Endpoint.

## Inspector

Built-in Debug-Tool im UI: live-call gegen einen MCP-Server (single oder via Namespace), zeigt Tools-List, Resources-List, Prompts-List, ermoglicht Test-Tool-Calls. Nutzbar zum Debuggen ohne externen Client.

## App Store

UI bietet "App Store" zum Ein-Klick-Install populaerer MCP-Server (filesystem, git, hackernews, etc.).

## Bulk-Operations

- **Export** alle Servers/Namespaces/Endpoints als JSON
- **Import JSON** mehrere Servers auf einmal
- Duplicate names → Update; invalide Configs → Skip mit Error

## Was MetaMCP NICHT direkt bietet

- **Custom OAuth-Provider** (nutzt better-auth/OIDC fuer Login)
- **Persistente Server-State** zwischen Restarts (jeder Server-Container fork bekommt fresh state)
- **Backup von Configs** als built-in (DB-backup via PostgreSQL muss separat)
- **REST-API** fuer Admin (intern tRPC; via metamcp-admin-mcp wrapper nutzbar)
