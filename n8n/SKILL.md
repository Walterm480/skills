---
name: n8n
description: Interact with a local n8n automation server via REST API. Use when the user asks to create, list, activate, deactivate, delete, or trigger workflows; view or manage executions; or automate tasks using n8n. Also use when the user asks what workflows exist, wants to run a workflow, or wants to build automations in n8n.
---

# n8n Skill

Steuere den lokalen n8n-Server per REST API.

## Konfiguration

- **Base URL**: `http://host.docker.internal:5678/api/v1`
- **API-Key**: gespeichert in `~/.openclaw/workspace/.n8n_api_key`
- **Auth-Header**: `X-N8N-API-KEY: <key>`

API-Key laden:
```bash
N8N_KEY=$(cat ~/.openclaw/workspace/.n8n_api_key)
```

## Schnell-Referenz: Wichtigste Endpoints

### Workflows

```bash
# Alle Workflows auflisten
curl -s -H "X-N8N-API-KEY: $N8N_KEY" http://host.docker.internal:5678/api/v1/workflows | python3 -m json.tool

# Nur aktive Workflows
curl -s -H "X-N8N-API-KEY: $N8N_KEY" "http://host.docker.internal:5678/api/v1/workflows?active=true" | python3 -m json.tool

# Einzelnen Workflow abrufen
curl -s -H "X-N8N-API-KEY: $N8N_KEY" http://host.docker.internal:5678/api/v1/workflows/{id} | python3 -m json.tool

# Workflow erstellen (JSON-Body erforderlich)
curl -s -X POST -H "X-N8N-API-KEY: $N8N_KEY" -H "Content-Type: application/json" \
  -d '{"name":"Mein Workflow","nodes":[],"connections":{},"settings":{}}' \
  http://host.docker.internal:5678/api/v1/workflows | python3 -m json.tool

# Workflow aktivieren
curl -s -X PATCH -H "X-N8N-API-KEY: $N8N_KEY" -H "Content-Type: application/json" \
  -d '{"active":true}' \
  http://host.docker.internal:5678/api/v1/workflows/{id} | python3 -m json.tool

# Workflow deaktivieren
curl -s -X PATCH -H "X-N8N-API-KEY: $N8N_KEY" -H "Content-Type: application/json" \
  -d '{"active":false}' \
  http://host.docker.internal:5678/api/v1/workflows/{id} | python3 -m json.tool

# Workflow löschen
curl -s -X DELETE -H "X-N8N-API-KEY: $N8N_KEY" http://host.docker.internal:5678/api/v1/workflows/{id}
```

### Executions (Ausführungen)

```bash
# Alle Ausführungen auflisten
curl -s -H "X-N8N-API-KEY: $N8N_KEY" http://host.docker.internal:5678/api/v1/executions | python3 -m json.tool

# Ausführungen eines bestimmten Workflows
curl -s -H "X-N8N-API-KEY: $N8N_KEY" "http://host.docker.internal:5678/api/v1/executions?workflowId={id}" | python3 -m json.tool

# Einzelne Ausführung abrufen (mit Daten)
curl -s -H "X-N8N-API-KEY: $N8N_KEY" "http://host.docker.internal:5678/api/v1/executions/{id}?includeData=true" | python3 -m json.tool

# Ausführung löschen
curl -s -X DELETE -H "X-N8N-API-KEY: $N8N_KEY" http://host.docker.internal:5678/api/v1/executions/{id}
```

### Credentials (Zugangsdaten)

```bash
# Alle Credentials auflisten
curl -s -H "X-N8N-API-KEY: $N8N_KEY" http://host.docker.internal:5678/api/v1/credentials | python3 -m json.tool

# Credential löschen
curl -s -X DELETE -H "X-N8N-API-KEY: $N8N_KEY" http://host.docker.internal:5678/api/v1/credentials/{id}
```

### Tags

```bash
# Alle Tags auflisten
curl -s -H "X-N8N-API-KEY: $N8N_KEY" http://host.docker.internal:5678/api/v1/tags | python3 -m json.tool

# Tag erstellen
curl -s -X POST -H "X-N8N-API-KEY: $N8N_KEY" -H "Content-Type: application/json" \
  -d '{"name":"mein-tag"}' \
  http://host.docker.internal:5678/api/v1/tags | python3 -m json.tool
```

### Eigene Info

```bash
# Aktuellen User abrufen
curl -s -H "X-N8N-API-KEY: $N8N_KEY" http://host.docker.internal:5678/api/v1/users/me | python3 -m json.tool
```

## Pagination

Standard: 100 Ergebnisse pro Seite, max 250.

```bash
# Mit Limit
curl -s -H "X-N8N-API-KEY: $N8N_KEY" "http://host.docker.internal:5678/api/v1/workflows?limit=250" | python3 -m json.tool

# Nächste Seite per Cursor
curl -s -H "X-N8N-API-KEY: $N8N_KEY" "http://host.docker.internal:5678/api/v1/workflows?cursor=<nextCursor>" | python3 -m json.tool
```

Response-Format bei Pagination:
```json
{
  "data": [...],
  "nextCursor": "MTIzZTQ1Njc..."
}
```

## Workflow-JSON-Struktur

Minimal-Workflow zum Erstellen:
```json
{
  "name": "Workflow Name",
  "nodes": [
    {
      "id": "unique-id",
      "name": "Start",
      "type": "n8n-nodes-base.start",
      "typeVersion": 1,
      "position": [240, 300],
      "parameters": {}
    }
  ],
  "connections": {},
  "settings": {
    "executionOrder": "v1"
  }
}
```

## Hinweise

- n8n läuft auf **localhost:5678** — nur aus dem lokalen Netz erreichbar
- Beim Testen: Workflow auf **Inactive** lassen, erst nach Tests aktivieren
- Execution-Typen: `manual` (Testzwecke), `production` (automatisch via Trigger)
- API-Version: v1
