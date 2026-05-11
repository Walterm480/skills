# Client Integration mit MetaMCP

Wie verschiedene MCP-Clients mit MetaMCP-Endpoints verbinden.

## Allgemeines Pattern

Pro Endpoint hat MetaMCP automatisch 4 URL-Formate:
```
${META_URL}/metamcp/<endpoint>/sse        ← Legacy SSE
${META_URL}/metamcp/<endpoint>/mcp        ← Streamable HTTP (preferred)
${META_URL}/metamcp/<endpoint>/api        ← OpenAPI REST (non-MCP-Clients)
${META_URL}/metamcp/<endpoint>/api/openapi.json
```

Auth: `Authorization: Bearer sk_mt_...` oder OAuth-Flow.

## Cursor (Streamable HTTP — preferred)

Cursor `~/.cursor/mcp.json` (oder Workspace `.cursor/mcp.json`):

```json
{
  "mcpServers": {
    "MetaMCP": {
      "type": "http",
      "url": "http://192.168.80.207:12008/metamcp/dev-tools/mcp",
      "headers": {
        "Authorization": "Bearer sk_mt_xxxxxxxxxxxxxxxx"
      }
    }
  }
}
```

Nach Save: **Cursor neu starten** oder **Settings → MCP → Refresh**.

## Claude Desktop (STDIO via mcp-remote-Wrapper)

Claude Desktop spricht NUR STDIO. Brauchst Wrapper-Tool, das HTTP zu STDIO bridged.

### Variante 1: `mcp-remote` (npm package)

```json
{
  "mcpServers": {
    "MetaMCP-DevTools": {
      "command": "npx",
      "args": [
        "-y",
        "mcp-remote",
        "http://192.168.80.207:12008/metamcp/dev-tools/mcp",
        "--header",
        "Authorization:Bearer sk_mt_xxxxxxxxxxxxxxxx"
      ]
    }
  }
}
```

Pfad: `~/Library/Application Support/Claude/claude_desktop_config.json` (macOS) oder `%APPDATA%\Claude\claude_desktop_config.json` (Windows).

### Variante 2: Native HTTP (neuere Claude Desktop)

Neuere Versionen unterstuetzen `type: "http"` direkt:

```json
{
  "mcpServers": {
    "MetaMCP": {
      "type": "http",
      "url": "http://192.168.80.207:12008/metamcp/dev-tools/mcp",
      "headers": {
        "Authorization": "Bearer sk_mt_xxx"
      }
    }
  }
}
```

### Variante 3: OAuth-Flow

Wenn Endpoint OAuth nutzt, Claude Desktop registriert sich automatisch:

```json
{
  "mcpServers": {
    "MetaMCP": {
      "type": "http",
      "url": "http://192.168.80.207:12008/metamcp/dev-tools/mcp"
    }
  }
}
```

Beim ersten Start oeffnet Claude Desktop einen Browser-Login. Nach Login: Token wird automatisch gespeichert.

## Open WebUI (OpenAPI REST)

Open WebUI kann OpenAPI-Endpoints als Tool-Provider nutzen:

1. **Settings → External Tools → Add Tool**
2. **Type**: OpenAPI
3. **URL**: `http://192.168.80.207:12008/metamcp/<endpoint>/api/openapi.json`
4. **Auth**: Bearer Token → `sk_mt_xxx`
5. Save & Refresh

Die Tools erscheinen dann in der Modell-Tools-Liste.

## n8n (HTTP-Request-Node)

n8n hat keinen built-in MCP-Client, aber kann den OpenAPI-REST nutzen:

1. HTTP Request Node
2. URL: `http://192.168.80.207:12008/metamcp/<endpoint>/api/tools/<tool_name>`
3. Method: POST
4. Headers:
   - `Authorization: Bearer sk_mt_xxx`
   - `Content-Type: application/json`
5. Body: Tool-Argumente als JSON

Tool-Namen aus dem OpenAPI-Schema:
```bash
curl -sk -H "Authorization: Bearer $META_API_KEY" \
  $META_URL/metamcp/<endpoint>/api/openapi.json | jq '.paths | keys'
```

## Open WebUI Pipeline / Function

Falls custom Function/Pipeline noetig:

```python
import requests

def get_news(query: str):
    r = requests.post(
        f"{META_URL}/metamcp/news-endpoint/api/tools/hackernews__get_top_stories",
        headers={"Authorization": f"Bearer {API_KEY}"},
        json={"limit": 10}
    )
    return r.json()
```

## red (openclaw)

red ist ein openclaw-bot mit eingebauter MCP-Unterstuetzung. MetaMCP-Endpoints werden in `dotopenclaw/openclaw.json` eingetragen:

```json
{
  "mcp.servers": {
    "metamcp-dev": {
      "type": "http",
      "url": "http://192.168.80.207:12008/metamcp/dev-tools/mcp",
      "headers": {
        "Authorization": "Bearer ${env:METAMCP_API_KEY_MAIN}"
      }
    }
  }
}
```

env-vars in `/home/walter/red/.env`:
```bash
METAMCP_API_KEY_MAIN=sk_mt_xxx
```

Nach Restart: `docker compose restart red`. Tools im Bot pruefen via `openclaw mcp list`.

## hermes_anton (auch openclaw)

Identisch zu red, aber separater Container + eigene API-Keys (nicht teilen!).

## VSCode (mit Continue oder andere MCP-Extensions)

Continue's `~/.continue/config.json`:

```json
{
  "experimental": {
    "modelContextProtocolServers": [
      {
        "transport": {
          "type": "streamable-http",
          "url": "http://192.168.80.207:12008/metamcp/dev-tools/mcp",
          "requestOptions": {
            "headers": {
              "Authorization": "Bearer sk_mt_xxx"
            }
          }
        }
      }
    ]
  }
}
```

## Zed Editor

Zed `~/.config/zed/settings.json`:

```json
{
  "context_servers": {
    "metamcp": {
      "command": {
        "path": "npx",
        "args": [
          "-y", "mcp-remote",
          "http://192.168.80.207:12008/metamcp/dev-tools/mcp",
          "--header", "Authorization:Bearer sk_mt_xxx"
        ]
      }
    }
  }
}
```

## Custom Python-Client

Mit dem offiziellen `mcp` SDK:

```python
import asyncio
from mcp import ClientSession
from mcp.client.streamable_http import streamablehttp_client

async def main():
    headers = {"Authorization": "Bearer sk_mt_xxx"}
    async with streamablehttp_client(
        url="http://192.168.80.207:12008/metamcp/dev-tools/mcp",
        headers=headers
    ) as (read, write, _):
        async with ClientSession(read, write) as session:
            await session.initialize()
            tools = await session.list_tools()
            print(tools)
            
            result = await session.call_tool(
                "filesystem__read_file",
                {"path": "/tmp/test.txt"}
            )
            print(result)

asyncio.run(main())
```

## Test eines neuen Clients

Standard-Sanity-Check:

```bash
source <(scripts/meta_use.sh main)

# 1. OpenAPI laden (zeigt alle Tools)
scripts/meta_call.sh /metamcp/<endpoint>/api/openapi.json

# 2. Test einen Tool-Call
curl -sk -X POST $META_URL/metamcp/<endpoint>/api/tools/<server>__<tool> \
  -H "Authorization: Bearer $META_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{}'
```

## Typische Connection-Errors

| Error | Cause | Fix |
|-------|-------|-----|
| Connection refused | MetaMCP not running | `docker ps | grep metamcp` |
| 401 | API-Key invalid | UI → API Keys → re-create |
| 403 | Key not scoped to endpoint | UI → API Keys → assign endpoint |
| 404 | Endpoint name wrong | UI → Endpoints → check slug |
| Tool not found | Tool prefix missing | Use `<server>__<tool>` format |
| Empty tool list | Inactive-Filter Middleware nicht aktiv | UI → Namespace → Middleware |
