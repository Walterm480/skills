---
name: google-docs
description: Google Docs erstellen und bearbeiten für red@s-engineering.ch.
---

## Google Docs Skill

### Token Refresh

```python
import json, urllib.request, urllib.parse

with open("/root/.openclaw/workspace/.google_oauth_token.json") as f:
    creds = json.load(f)

data = urllib.parse.urlencode({
    "client_id": creds["client_id"],
    "client_secret": creds["client_secret"],
    "refresh_token": creds["refresh_token"],
    "grant_type": "refresh_token"
}).encode()

req = urllib.request.Request("https://oauth2.googleapis.com/token", data=data, method="POST")
with urllib.request.urlopen(req) as r:
    access_token = json.load(r)["access_token"]

headers = {"Authorization": f"Bearer {access_token}", "Content-Type": "application/json"}
```

### Dokument erstellen

```python
body = json.dumps({"title": "Mein Dokument"}).encode()
req = urllib.request.Request("https://docs.googleapis.com/v1/documents", data=body, headers=headers, method="POST")
with urllib.request.urlopen(req) as r:
    doc = json.load(r)
doc_id = doc["documentId"]
print("Erstellt:", doc_id)
print("URL:", f"https://docs.google.com/document/d/{doc_id}/edit")
```

Das Dokument ist automatisch in Google Drive verfügbar.

### Dokument lesen

```python
doc_id = "DOCUMENT_ID_HIER"
url = f"https://docs.googleapis.com/v1/documents/{doc_id}"
req = urllib.request.Request(url, headers=headers)
with urllib.request.urlopen(req) as r:
    doc = json.load(r)
# Titel
print(doc["title"])
# Text aus allen Paragraphen extrahieren
for elem in doc.get("body", {}).get("content", []):
    para = elem.get("paragraph")
    if para:
        for pe in para.get("elements", []):
            tr = pe.get("textRun")
            if tr:
                print(tr["content"], end="")
```

### Text einfügen (batchUpdate)

```python
doc_id = "DOCUMENT_ID_HIER"
# Index 1 = Anfang des Dokuments
body = json.dumps({
    "requests": [
        {
            "insertText": {
                "location": {"index": 1},
                "text": "Hallo Welt!\n"
            }
        }
    ]
}).encode()

url = f"https://docs.googleapis.com/v1/documents/{doc_id}:batchUpdate"
req = urllib.request.Request(url, data=body, headers=headers, method="POST")
with urllib.request.urlopen(req) as r:
    result = json.load(r)
print("Aktualisiert")
```

### Text am Ende einfügen

```python
# Erst Dokumentlänge ermitteln
url = f"https://docs.googleapis.com/v1/documents/{doc_id}"
req = urllib.request.Request(url, headers=headers)
with urllib.request.urlopen(req) as r:
    doc = json.load(r)
end_index = doc["body"]["content"][-1]["endIndex"] - 1

body = json.dumps({
    "requests": [{"insertText": {"location": {"index": end_index}, "text": "\nNeuer Text"}}]
}).encode()
url = f"https://docs.googleapis.com/v1/documents/{doc_id}:batchUpdate"
req = urllib.request.Request(url, data=body, headers=headers, method="POST")
with urllib.request.urlopen(req) as r:
    json.load(r)
```

### Hinweise
- Dokument-ID steht in der URL: `docs.google.com/document/d/{ID}/edit`
- Nach Erstellung ist das Doc automatisch in Drive unter "Meine Ablage"
- Für Formatting: `updateTextStyle` in batchUpdate verwenden
- Scopes benötigt: `https://www.googleapis.com/auth/documents`
