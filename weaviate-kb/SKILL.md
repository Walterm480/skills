---
name: weaviate-kb
description: Sucht und speichert Wissen in der Weaviate KnowledgeBase und im Red Langzeitspeicher
---

# Weaviate KnowledgeBase + Red Langzeitspeicher

Weaviate laeuft auf 192.168.80.208:8090.
API-Key: de1228261c7dccc658434241fa5a222bf85929710be80d3f3c18fe6529b77af2

## Zwei Collections

1. **KnowledgeBase** — Geteiltes Wissen (alle Bots)
2. **RedMemory** — Reds persoenlicher Langzeitspeicher (nur Red)

## KnowledgeBase durchsuchen

```python
import requests, json
WEAVIATE = "http://192.168.80.208:8090"
WKEY = "de1228261c7dccc658434241fa5a222bf85929710be80d3f3c18fe6529b77af2"
query = "SUCHANFRAGE"
gql = {"query": '{ Get { KnowledgeBase(bm25: {query: "' + query + '", properties: ["query_original","fact_en","core_facts"]} limit: 5) { query_original fact_en source_url _additional { score } } } }'}
r = requests.post(f"{WEAVIATE}/v1/graphql", headers={"Authorization": f"Bearer {WKEY}"}, json=gql)
results = r.json().get("data", {}).get("Get", {}).get("KnowledgeBase", [])
for item in results:
    print(f"Score {item['_additional']['score']}: {item['fact_en']}")
```

## In KnowledgeBase speichern

```python
import requests
from datetime import datetime, timezone
WEAVIATE = "http://192.168.80.208:8090"
WKEY = "de1228261c7dccc658434241fa5a222bf85929710be80d3f3c18fe6529b77af2"
obj = {"class": "KnowledgeBase", "properties": {
    "query_original": "THEMA",
    "query_en": "THEMA_EN",
    "fact_en": "FAKT",
    "confidence": 0.85,
    "source_url": "QUELLE",
    "source_lang": "de",
    "source_engine": "red",
    "conflicts": [],
    "core_facts": ["KURZFASSUNG"],
    "created_at": datetime.now(timezone.utc).isoformat()
}}
r = requests.post(f"{WEAVIATE}/v1/objects", headers={"Authorization": f"Bearer {WKEY}"}, json=obj)
print("Gespeichert:", r.json().get("id"))
```

## RedMemory durchsuchen (Langzeitspeicher)

```python
import requests
WEAVIATE = "http://192.168.80.208:8090"
WKEY = "de1228261c7dccc658434241fa5a222bf85929710be80d3f3c18fe6529b77af2"
query = "SUCHANFRAGE"
gql = {"query": '{ Get { RedMemory(bm25: {query: "' + query + '", properties: ["content","category","tags"]} limit: 10) { content category tags source created_at _additional { score } } } }'}
r = requests.post(f"{WEAVIATE}/v1/graphql", headers={"Authorization": f"Bearer {WKEY}"}, json=gql)
results = r.json().get("data", {}).get("Get", {}).get("RedMemory", [])
for item in results:
    print(f"[{item.get('category','')}] {item['content'][:100]}")
```

## In RedMemory speichern

```python
import requests
from datetime import datetime, timezone
WEAVIATE = "http://192.168.80.208:8090"
WKEY = "de1228261c7dccc658434241fa5a222bf85929710be80d3f3c18fe6529b77af2"
obj = {"class": "RedMemory", "properties": {
    "content": "WAS DU GELERNT HAST",
    "category": "server|workflow|user|error|config",
    "tags": ["tag1", "tag2"],
    "source": "KONTEXT",
    "created_at": datetime.now(timezone.utc).isoformat()
}}
r = requests.post(f"{WEAVIATE}/v1/objects", headers={"Authorization": f"Bearer {WKEY}"}, json=obj)
print("Gespeichert:", r.json().get("id"))
```

## RedMemory loeschen (einzeln)

```python
import requests
WEAVIATE = "http://192.168.80.208:8090"
WKEY = "de1228261c7dccc658434241fa5a222bf85929710be80d3f3c18fe6529b77af2"
obj_id = "UUID_HIER"
r = requests.delete(f"{WEAVIATE}/v1/objects/RedMemory/{obj_id}", headers={"Authorization": f"Bearer {WKEY}"})
print("Geloescht:", r.status_code)
```

## Kategorien fuer RedMemory

- **server** — Server-Zustaende, Hardware, Konfigurationen
- **workflow** — Gelernte Ablaeufe, Befehle die funktionieren
- **user** — Was du ueber Walter lernst
- **error** — Fehler und deren Loesungen
- **config** — Konfigurationsdetails die sich aendern koennen

## Regeln

1. Bei jeder Aufgabe: erst RedMemory nach relevantem Wissen durchsuchen
2. Nach jeder geloesten Aufgabe: Erkenntnis in RedMemory speichern
3. Geteiltes Wissen (fuer alle Bots nuetzlich) → KnowledgeBase
4. Persoenliches Wissen (nur fuer Red relevant) → RedMemory
5. Keine Duplikate: erst suchen, dann speichern
