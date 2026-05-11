---
name: google-gmail-read
description: Gmail Emails lesen, suchen und verwalten für red@s-engineering.ch.
---

## Google Gmail Read Skill

### Token Refresh

```python
import json, urllib.request, urllib.parse, base64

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

headers = {"Authorization": f"Bearer {access_token}"}
```

### Emails auflisten / suchen

```python
# Suchbegriff: Gmail-Query-Syntax (wie in der Suchleiste)
# Beispiele: "from:walter", "subject:Rechnung", "is:unread", "label:INBOX"
q = urllib.parse.quote("is:unread label:INBOX")
url = f"https://gmail.googleapis.com/gmail/v1/users/me/messages?q={q}&maxResults=20"
req = urllib.request.Request(url, headers=headers)
with urllib.request.urlopen(req) as r:
    result = json.load(r)
messages = result.get("messages", [])
print(f"{len(messages)} Emails gefunden")
for m in messages:
    print(m["id"])
```

Labels: `INBOX`, `SENT`, `UNREAD`, `STARRED`, `TRASH`, `SPAM`

### Email lesen

```python
message_id = "MESSAGE_ID_HIER"
url = f"https://gmail.googleapis.com/gmail/v1/users/me/messages/{message_id}?format=full"
req = urllib.request.Request(url, headers=headers)
with urllib.request.urlopen(req) as r:
    msg = json.load(r)

# Header lesen
header_map = {h["name"]: h["value"] for h in msg["payload"]["headers"]}
print("Von:", header_map.get("From"))
print("Betreff:", header_map.get("Subject"))
print("Datum:", header_map.get("Date"))
```

### Body dekodieren

```python
def decode_body(payload):
    """Dekodiert Email-Body aus base64url."""
    # Direkt im payload
    if "body" in payload and payload["body"].get("data"):
        data = payload["body"]["data"].replace("-", "+").replace("_", "/")
        return base64.b64decode(data + "==").decode("utf-8", errors="replace")
    # In parts (multipart Emails)
    for part in payload.get("parts", []):
        if part["mimeType"] in ("text/plain", "text/html"):
            if part["body"].get("data"):
                data = part["body"]["data"].replace("-", "+").replace("_", "/")
                return base64.b64decode(data + "==").decode("utf-8", errors="replace")
        # Verschachtelte parts (multipart/alternative)
        result = decode_body(part)
        if result:
            return result
    return ""

body_text = decode_body(msg["payload"])
print(body_text[:500])
```

### Email als gelesen markieren

```python
body = json.dumps({"removeLabelIds": ["UNREAD"]}).encode()
url = f"https://gmail.googleapis.com/gmail/v1/users/me/messages/{message_id}/modify"
req = urllib.request.Request(url, data=body, headers={**headers, "Content-Type": "application/json"}, method="POST")
urllib.request.urlopen(req)
```

### Hinweise
- Format-Optionen: `full` (komplett), `metadata` (nur Header), `minimal` (IDs+Labels)
- Gmail-Query: Standard Gmail-Suchoperatoren (`from:`, `to:`, `subject:`, `after:`, `before:`, `has:attachment`)
- Für Email senden: gmail-send Skill nutzen
- Scopes benötigt: `https://www.googleapis.com/auth/gmail.readonly` oder `gmail.modify`
