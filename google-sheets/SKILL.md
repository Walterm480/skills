---
name: google-sheets
description: Google Sheets erstellen, lesen und bearbeiten für red@s-engineering.ch.
---

## Google Sheets Skill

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

### Sheet erstellen

```python
body = json.dumps({
    "properties": {"title": "Meine Tabelle"},
    "sheets": [{"properties": {"title": "Sheet1"}}]
}).encode()

req = urllib.request.Request("https://sheets.googleapis.com/v4/spreadsheets", data=body, headers=headers, method="POST")
with urllib.request.urlopen(req) as r:
    sheet = json.load(r)
sheet_id = sheet["spreadsheetId"]
print("Erstellt:", sheet_id)
print("URL:", f"https://docs.google.com/spreadsheets/d/{sheet_id}/edit")
```

### Werte lesen

```python
import urllib.parse
sheet_id = "SPREADSHEET_ID_HIER"
range_ = urllib.parse.quote("Sheet1!A1:Z100")
url = f"https://sheets.googleapis.com/v4/spreadsheets/{sheet_id}/values/{range_}"
req = urllib.request.Request(url, headers=headers)
with urllib.request.urlopen(req) as r:
    data = json.load(r)
rows = data.get("values", [])
for row in rows:
    print(row)
```

### Werte schreiben (überschreiben)

```python
sheet_id = "SPREADSHEET_ID_HIER"
range_ = urllib.parse.quote("Sheet1!A1")
body = json.dumps({
    "values": [
        ["Name", "Email", "Datum"],
        ["Walter", "walter@s-engineering.ch", "2026-04-03"]
    ]
}).encode()

url = f"https://sheets.googleapis.com/v4/spreadsheets/{sheet_id}/values/{range_}?valueInputOption=RAW"
req = urllib.request.Request(url, data=body, headers=headers, method="PUT")
with urllib.request.urlopen(req) as r:
    result = json.load(r)
print(f"Aktualisiert: {result[updatedCells]} Zellen")
```

### Zeile anhängen

```python
sheet_id = "SPREADSHEET_ID_HIER"
range_ = urllib.parse.quote("Sheet1!A:Z")
body = json.dumps({
    "values": [["Neue Zeile", "Wert2", "Wert3"]]
}).encode()

url = f"https://sheets.googleapis.com/v4/spreadsheets/{sheet_id}/values/{range_}:append?valueInputOption=RAW&insertDataOption=INSERT_ROWS"
req = urllib.request.Request(url, data=body, headers=headers, method="POST")
with urllib.request.urlopen(req) as r:
    result = json.load(r)
print("Angehängt:", result["updates"]["updatedRange"])
```

### Hinweise
- Spreadsheet-ID steht in der URL: `docs.google.com/spreadsheets/d/{ID}/edit`
- Range-Format: `SheetName!A1:Z100` (URL-encoded übergeben)
- `valueInputOption=USER_ENTERED` für Formeln, `RAW` für Rohwerte
- Sheet ist nach Erstellung automatisch in Google Drive
