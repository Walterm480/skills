---
name: google-drive
description: Dateien in Google Drive lesen, hochladen, suchen und teilen für red@s-engineering.ch.
---

## Google Drive Skill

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

headers = {"Authorization": f"Bearer {access_token}"}
```

### Dateien auflisten

```python
url = "https://www.googleapis.com/drive/v3/files?fields=files(id,name,mimeType)&pageSize=50"
req = urllib.request.Request(url, headers=headers)
with urllib.request.urlopen(req) as r:
    files = json.load(r)["files"]
for f in files:
    print(f["id"], f["name"], f["mimeType"])
```

### Datei suchen

```python
suchbegriff = "Rechnung"
import urllib.parse
q = urllib.parse.quote(f"name contains '{suchbegriff}'")
url = f"https://www.googleapis.com/drive/v3/files?q={q}&fields=files(id,name,mimeType)"
req = urllib.request.Request(url, headers=headers)
with urllib.request.urlopen(req) as r:
    results = json.load(r)["files"]
for f in results:
    print(f["id"], f["name"])
```

### Datei herunterladen

```python
file_id = "FILE_ID_HIER"
url = f"https://www.googleapis.com/drive/v3/files/{file_id}?alt=media"
req = urllib.request.Request(url, headers=headers)
with urllib.request.urlopen(req) as r:
    content = r.read()
with open("downloaded_file", "wb") as f:
    f.write(content)
```

### Datei hochladen (multipart)

```python
import email.mime.multipart, email.mime.base, email.mime.application

file_path = "/path/to/file.pdf"
file_name = "file.pdf"
mime_type = "application/pdf"

with open(file_path, "rb") as f:
    file_content = f.read()

metadata = json.dumps({"name": file_name}).encode()
boundary = "boundary_xyz"
body = (
    f"--{boundary}\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n".encode()
    + metadata + f"\r\n--{boundary}\r\nContent-Type: {mime_type}\r\n\r\n".encode()
    + file_content + f"\r\n--{boundary}--".encode()
)
upload_headers = {
    "Authorization": f"Bearer {access_token}",
    "Content-Type": f"multipart/related; boundary={boundary}"
}
url = "https://www.googleapis.com/upload/drive/v3/files?uploadType=multipart"
req = urllib.request.Request(url, data=body, headers=upload_headers, method="POST")
with urllib.request.urlopen(req) as r:
    result = json.load(r)
print("Hochgeladen:", result["id"])
```

### Hinweise
- Für Google Docs/Sheets exportieren: `?alt=media&mimeType=application/pdf`
- Ordner erstellen: POST mit `mimeType: "application/vnd.google-apps.folder"`
- Teilen: PATCH `/drive/v3/files/{fileId}` mit permissions
