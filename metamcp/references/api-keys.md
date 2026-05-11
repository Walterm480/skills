# API-Keys & Auth in MetaMCP

## Auth-Uebersicht

MetaMCP unterscheidet zwischen **Endpoint-Auth** (Clients connecten zu Endpoints) und **Admin-Auth** (Verwaltung der MetaMCP-Instance selbst).

| Auth-Typ | Token | Verwendung |
|----------|-------|------------|
| **API-Key** | `sk_mt_...` | Endpoint-Calls (MCP-Clients) |
| **OAuth** | OAuth-Bearer | Endpoint-Calls (MCP-Spec-konforme Clients) |
| **Session-Cookie** | `better-auth.session_token=...` | Admin-tRPC-API |
| **OIDC** | OIDC-Token | Enterprise-SSO Login (Browser-UI) |

## API-Keys (`sk_mt_...`)

### Erstellen via UI

1. **API Keys → Create API Key**
2. Felder:
   - **Name**: `cursor-key` (descriptive)
   - **Endpoints**: Multi-Select (welchen Endpoints darf dieser Key zugreifen)
   - **Expiration**: optional
3. **WICHTIG**: Token wird **EINMAL** angezeigt — sofort kopieren!
4. Format: `sk_mt_<32 Zeichen>`

### Verwendung (MCP-Client)

```
Authorization: Bearer sk_mt_xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx
```

### Per-Endpoint-Keys vs. Master-Keys

- **Per-Endpoint** — Key gilt nur fuer ausgewaehlte Endpoints (sicherer, granular)
- **Master-Key** — fuer alle Endpoints (einfacher, weniger granular)

Empfehlung: Per-Endpoint, ausser fuer Admin-Tools wie metamcp-admin-mcp.

### Keys verwalten

UI: **API Keys**:
- Liste aller Keys mit Status, Endpoints, last-used, expires
- Key revoken (sofort ungueltig)
- Endpoints aendern (re-authorize keys)

## OAuth (MCP-Spec 2025-06-18)

MetaMCP implementiert den **MCP OAuth-Flow** vollstaendig.

### Endpunkte (pro Endpoint)

```
${META_URL}/metamcp/<endpoint>/.well-known/oauth-protected-resource
${META_URL}/metamcp/<endpoint>/.well-known/oauth-authorization-server
${META_URL}/oauth/authorize
${META_URL}/oauth/token
${META_URL}/oauth/register
```

### Client-Flow (vereinfacht)

1. Client (z.B. Claude Desktop) sieht Endpoint-URL
2. Client GET `/.well-known/oauth-authorization-server` → erfaehrt OAuth-Endpoints
3. Client POST `/oauth/register` → registriert sich dynamisch (Dynamic Client Registration)
4. Client redirected User zu `/oauth/authorize` (User logged sich in MetaMCP-UI ein)
5. Auth-Code → Client tauscht via `/oauth/token` gegen Access-Token
6. Client nutzt Access-Token fuer alle weiteren Requests

### OAuth aktivieren

Bei Endpoint-Erstellung Auth `OAuth` waehlen — Rest passiert automatisch.

## Session-Cookie (Admin-API)

Fuer **Admin-API-Calls** via tRPC braucht es eine **Browser-Session**, nicht API-Key.

### Cookie aus Browser holen

1. Im Browser einloggen: `http://${META_HOST}:${META_PORT}/`
2. F12 (DevTools) → **Application** → **Cookies** → `${META_URL}`
3. Cookie `better-auth.session_token` kopieren
4. In env: 
   ```bash
   export METAMCP_SESSION_MAIN='better-auth.session_token=eyJh...'
   ```

### Verwendung

```bash
source <(scripts/meta_use.sh main)

# Beispiel: List MCP Servers via Admin-tRPC
curl -sk -X POST -b "$META_SESSION" \
  "${META_URL}/api/trpc/frontend.mcpServers.list" \
  -H "Content-Type: application/json" \
  -d '{}' | jq .
```

### Session-Cookie Refresh

Default-Lifetime: 7 Tage. Bei 401:
1. Im Browser ausloggen + neu einloggen (oder einfach Browser-Tab refreshen wenn noch aktiv)
2. Cookie neu kopieren
3. env-var updaten

## OIDC (Enterprise-SSO)

Fuer Enterprise-Logins. Konfiguriert via env-vars im Container:

```yaml
environment:
  OIDC_CLIENT_ID: <client-id>
  OIDC_CLIENT_SECRET: <client-secret>
  OIDC_ISSUER_URL: https://auth.company.com
  OIDC_REDIRECT_URI: ${META_URL}/api/auth/callback/oidc
```

Login-Page bekommt automatisch "Login with SSO" Button.

## Auth-Best-Practices

| Tipp | Begruendung |
|------|-------------|
| **Per-Endpoint API-Keys** | Granularer Zugriff |
| **Keys nicht commiten** | env-vars / secrets manager |
| **OAuth fuer dynamic Clients** | Cursor / Claude Desktop |
| **Session-Cookie nur kurzfristig** | Hat Browser-Session-Lifetime |
| **Keys regelmaessig rotieren** | Bei Compromise: revoke + new |
| **No-Auth Endpoints vermeiden** | Auch im LAN gefaehrlich |

## Rate-Limiting via Keys

Pro Endpoint kann ein Rate-Limit gesetzt werden:

| Limit-Typ | Beispiel |
|-----------|----------|
| **Total Endpoint-Limit** | 1000 req/h gesamt |
| **Per-Key-Limit** | 100 req/h pro API-Key |
| **Per-IP-Limit** | 50 req/h pro Client-IP |

UI: **Endpoints → <name> → Rate-Limit → Configure**

Bei Ueberschreitung: HTTP 429.

## Token-Storage Konvention (red)

In `red/.env`:
```bash
METAMCP_API_KEY_MAIN=sk_mt_xxx
METAMCP_SESSION_MAIN='better-auth.session_token=...'
```

`scripts/meta_use.sh` resolved diese ueber TOKEN_VAR / SESSION_VAR.
NIEMALS Tokens im Skill committen — nur env-var-Namen.
