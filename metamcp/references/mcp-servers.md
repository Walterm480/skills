# MCP Servers in MetaMCP

MCP-Server sind die einzelnen Backend-Services. MetaMCP unterstuetzt drei Transport-Typen.

## Transport-Typen

| Type | Beschreibung | Wann nutzen |
|------|--------------|-------------|
| **STDIO** | Forkt einen Prozess; kommuniziert via stdin/stdout | Lokale npm-Packages, uvx, python-Scripts (haeufigster Typ) |
| **SSE** | Server-Sent Events ueber HTTP (legacy) | Aeltere remote MCPs |
| **STREAMABLE_HTTP** | Neuer MCP Standard fuer remote Server | Moderne remote MCPs (preferred) |

## STDIO Server (haeufigster Typ)

### Beispiel: Filesystem MCP via npx

In der UI unter **MCP Servers → Add Server**:

| Feld | Wert |
|------|------|
| Name | `filesystem` |
| Type | `STDIO` |
| Command | `npx` |
| Args | `-y @modelcontextprotocol/server-filesystem /tmp` |
| Env | (leer oder PATH-Vars) |

### Beispiel: Hackernews via uvx

| Feld | Wert |
|------|------|
| Name | `hackernews` |
| Type | `STDIO` |
| Command | `uvx` |
| Args | `mcp-hn` |

### Beispiel: Git-Helper

| Feld | Wert |
|------|------|
| Name | `git-helper` |
| Type | `STDIO` |
| Command | `uvx` |
| Args | `mcp-server-git --repository /home/user/myrepo` |

### Wichtig fuer STDIO

- Der Container muss `command` im PATH haben! (Default-Image hat nodejs/npx und uv/uvx vorinstalliert)
- Bei eigenen Binaries: Custom-Image bauen oder Volume-Mount nutzen
- Args koennen Whitespace haben — wird automatisch gesplittet
- Env-Vars als JSON: `{"GITHUB_TOKEN": "ghp_xxx"}`

## SSE Server

| Feld | Wert |
|------|------|
| Name | `remote-mcp` |
| Type | `SSE` |
| URL | `https://example.com/mcp/sse` |
| Bearer Token | `sk_xxx` (optional) |
| Headers | `{"X-Custom": "value"}` (optional) |

## STREAMABLE_HTTP Server (moderne remote MCPs)

| Feld | Wert |
|------|------|
| Name | `gemini-mcp` |
| Type | `STREAMABLE_HTTP` |
| URL | `https://api.example.com/mcp` |
| Bearer Token | `sk_xxx` |
| Headers | `{"Accept": "application/json"}` |

## Server-Eigenschaften

| Feld | Beschreibung |
|------|--------------|
| `name` | Eindeutig pro Org; wird in Namespace-Tools als Prefix benutzt |
| `description` | Optional, hilft bei Uebersicht |
| `type` | STDIO / SSE / STREAMABLE_HTTP |
| `command` | nur fuer STDIO |
| `args` | nur fuer STDIO (string, wird gesplittet) |
| `url` | nur fuer SSE / STREAMABLE_HTTP |
| `env` | env-vars als JSON-Objekt |
| `bearerToken` | optional fuer SSE/HTTP |
| `headers` | optional, JSON-Objekt fuer SSE/HTTP |
| `accessScope` | `private` (nur Ersteller) oder `public` (org-wide) |

## Server-Lifecycle

- STDIO-Server werden beim ersten Tool-Call geforkt (lazy)
- Server-Process bleibt **per session** offen, bis Client disconnected
- Bei Container-Restart: alle states fresh
- Server-Logs siehst du im UI unter **MCP Servers → <name> → Logs** (oder via `docker logs metamcp`)

## Test eines Servers (ohne Endpoint)

Im **Inspector** im UI:
1. **MCP Servers → <name> → Inspect**
2. zeigt verfuegbare Tools, Resources, Prompts
3. einzelne Tools testen mit Eingabe-JSON

## Häufige Custom-MCPs

```bash
# uvx (fast jeder Python MCP):
uvx mcp-server-git --repository /path
uvx mcp-server-time
uvx mcp-server-fetch

# npx (jeder npm MCP):
npx -y @modelcontextprotocol/server-filesystem /path
npx -y @modelcontextprotocol/server-github
npx -y @modelcontextprotocol/server-postgres postgresql://...
npx -y @modelcontextprotocol/server-puppeteer

# Custom binary in Container (env CMD setzen):
/usr/local/bin/my-mcp --config /etc/my-mcp.yml
```

## Custom-Image fuer eigene Tools

Wenn der MCP-Server zusaetzliche Binaries braucht:

```dockerfile
# Dockerfile.metamcp
FROM ghcr.io/metatool-ai/metamcp:latest
RUN apt-get update && apt-get install -y --no-install-recommends \
    sshpass openssh-client jq \
    && rm -rf /var/lib/apt/lists/*
```

```yaml
# docker-compose.yml override
services:
  metamcp:
    build:
      context: .
      dockerfile: Dockerfile.metamcp
```

## Public vs. Private Scope

- **Private** — nur du siehst & nutzst den Server
- **Public** — alle org-User koennen ihn in Namespaces einbinden

Aenderbar via UI: **MCP Servers → <name> → Settings → Access Scope**
