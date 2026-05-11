---
name: google-calendar
description: Verwalte Google Calendar für red@s-engineering.ch. Termine erstellen, auflisten, löschen.
---

## Google Calendar Skill

### Token Refresh

```python
import json, urllib.request, urllib.parse

with open("/root/.openclaw/workspace/.google_oauth_token.json") as f:
    creds = json.load(f)

calendar_id = creds.get("calendar_id", "primary")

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

### Events auflisten

```python
import urllib.request, json

url = f"https://www.googleapis.com/calendar/v3/calendars/{calendar_id}/events?orderBy=startTime&singleEvents=true"
req = urllib.request.Request(url, headers=headers)
with urllib.request.urlopen(req) as r:
    events = json.load(r)["items"]
for e in events:
    print(e["id"], e.get("summary"), e["start"].get("dateTime", e["start"].get("date")))
```

### Event erstellen

Datumsformat: RFC3339, z.B. `2026-04-03T10:00:00+01:00`

```python
body = json.dumps({
    "summary": "Meeting",
    "description": "Besprechung",
    "start": {"dateTime": "2026-04-03T10:00:00+01:00", "timeZone": "Europe/Zurich"},
    "end":   {"dateTime": "2026-04-03T11:00:00+01:00", "timeZone": "Europe/Zurich"}
}).encode()

url = f"https://www.googleapis.com/calendar/v3/calendars/{calendar_id}/events"
req = urllib.request.Request(url, data=body, headers=headers, method="POST")
with urllib.request.urlopen(req) as r:
    event = json.load(r)
print("Erstellt:", event["id"])
```

### Event löschen

```python
event_id = "EVENT_ID_HIER"
url = f"https://www.googleapis.com/calendar/v3/calendars/{calendar_id}/events/{event_id}"
req = urllib.request.Request(url, headers=headers, method="DELETE")
urllib.request.urlopen(req)
print("Gelöscht")
```

### Hinweise
- `calendar_id` wird aus dem Token-File gelesen (Feld: `calendar_id`), Fallback: `primary`
- Alle Zeiten in RFC3339 mit Zeitzone
- Bei 401: Token neu refreshen
