---
name: google-workspace
description: Verwalte Google Workspace Benutzerkonten über die Google Admin Directory API. Benutze diesen Skill wenn der Benutzer Google-Konten erstellen, bearbeiten, sperren, löschen, auflisten oder wiederherstellen möchte, Passwörter zurücksetzen will, Admin-Rechte vergeben oder entziehen möchte, oder Benutzerinfos (Name, Telefon, Abteilung etc.) aktualisieren will. Erfordert Google Workspace Admin-Zugang und Service Account mit Domain-Wide Delegation.
---

# Google Workspace Skill

Steuere Google Workspace Benutzerkonten über die Admin Directory API (v1).

## ⚠️ Voraussetzungen (einmalig einrichten)

Dieser Skill benötigt ein **Google Workspace**-Konto (kein privates Gmail) mit Admin-Rechten.

### Setup-Schritte

1. **Google Cloud Projekt** anlegen: [console.cloud.google.com](https://console.cloud.google.com)
2. **Admin SDK Directory API** aktivieren
3. **Service Account** erstellen (IAM & Admin → Service Accounts)
4. **JSON-Key** herunterladen und speichern unter: `~/.openclaw/workspace/.google_service_account.json`
5. **Domain-Wide Delegation** aktivieren:
   - Im Service Account: „Domain-Wide Delegation aktivieren"
   - Client ID merken
   - In der Google Admin Console: Sicherheit → API-Steuerung → Domain-Wide Delegation → Neu hinzufügen
   - Client ID eintragen + Scope: `https://www.googleapis.com/auth/admin.directory.user`
6. **Admin-E-Mail** in TOOLS.md eintragen (wird für Impersonation benötigt)

### Konfiguration prüfen
```bash
ls ~/.openclaw/workspace/.google_service_account.json && echo "Service Account vorhanden ✅"
```

---

## Token holen (Python-Helper)

Da die Google API OAuth2-Tokens mit JWT-Signatur benötigt, Python nutzen:

```bash
python3 ~/.openclaw/skills/google-workspace/scripts/get_token.py
```

Gibt einen Bearer-Token zurück, der 1 Stunde gültig ist.

---

## API-Endpoints (Base URL: `https://admin.googleapis.com/admin/directory/v1`)

Für alle Calls: `Authorization: Bearer <TOKEN>`

### Benutzer auflisten

```bash
TOKEN=$(python3 ~/.openclaw/skills/google-workspace/scripts/get_token.py)

# Alle Benutzer der Domain
curl -s -H "Authorization: Bearer $TOKEN" \
  "https://admin.googleapis.com/admin/directory/v1/users?customer=my_customer&maxResults=100" \
  | python3 -m json.tool

# Nach Domain filtern
curl -s -H "Authorization: Bearer $TOKEN" \
  "https://admin.googleapis.com/admin/directory/v1/users?domain=example.com" \
  | python3 -m json.tool
```

### Einzelnen Benutzer abrufen

```bash
curl -s -H "Authorization: Bearer $TOKEN" \
  "https://admin.googleapis.com/admin/directory/v1/users/user@example.com" \
  | python3 -m json.tool
```

### Benutzer erstellen

```bash
curl -s -X POST \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "primaryEmail": "neuer.user@example.com",
    "name": {
      "givenName": "Vorname",
      "familyName": "Nachname"
    },
    "password": "SicheresPasswort123!",
    "changePasswordAtNextLogin": true
  }' \
  "https://admin.googleapis.com/admin/directory/v1/users" \
  | python3 -m json.tool
```

### Benutzer aktualisieren (PATCH = nur geänderte Felder)

```bash
curl -s -X PUT \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "name": {"givenName": "Neuer Vorname"},
    "phones": [{"value": "+49 123 456789", "type": "work"}]
  }' \
  "https://admin.googleapis.com/admin/directory/v1/users/user@example.com" \
  | python3 -m json.tool
```

### Benutzer sperren / entsperren

```bash
# Sperren
curl -s -X PUT \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"suspended": true}' \
  "https://admin.googleapis.com/admin/directory/v1/users/user@example.com"

# Entsperren
curl -s -X PUT \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"suspended": false}' \
  "https://admin.googleapis.com/admin/directory/v1/users/user@example.com"
```

### Passwort zurücksetzen

```bash
curl -s -X PUT \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{
    "password": "NeuesPasswort456!",
    "changePasswordAtNextLogin": true
  }' \
  "https://admin.googleapis.com/admin/directory/v1/users/user@example.com"
```

### Admin-Rechte vergeben / entziehen

```bash
# Admin machen
curl -s -X POST \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"status": true}' \
  "https://admin.googleapis.com/admin/directory/v1/users/user@example.com/makeAdmin"

# Admin-Rechte entziehen
curl -s -X POST \
  -H "Authorization: Bearer $TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"status": false}' \
  "https://admin.googleapis.com/admin/directory/v1/users/user@example.com/makeAdmin"
```

### Benutzer löschen

```bash
curl -s -X DELETE \
  -H "Authorization: Bearer $TOKEN" \
  "https://admin.googleapis.com/admin/directory/v1/users/user@example.com"
# HTTP 200 = erfolgreich gelöscht
```

### Gelöschten Benutzer wiederherstellen (max. 20 Tage)

```bash
# Zuerst gelöschte User mit ihrer ID finden
curl -s -H "Authorization: Bearer $TOKEN" \
  "https://admin.googleapis.com/admin/directory/v1/users?customer=my_customer&showDeleted=true" \
  | python3 -m json.tool

# Dann per User-ID wiederherstellen
curl -s -X POST \
  -H "Authorization: Bearer $TOKEN" \
  "https://admin.googleapis.com/admin/directory/v1/users/USER_UNIQUE_ID/undelete"
```

---

## Felder-Referenz (wichtigste)

| Feld | Bedeutung |
|---|---|
| `primaryEmail` | Haupt-E-Mail (unveränderlich nach Erstellung ohne Rename) |
| `name.givenName` | Vorname |
| `name.familyName` | Nachname |
| `password` | Passwort (min. 8 Zeichen) |
| `changePasswordAtNextLogin` | Passwort bei nächstem Login ändern |
| `suspended` | Konto sperren/entsperren |
| `isAdmin` | Ist Super-Admin (read-only, via makeAdmin setzen) |
| `orgUnitPath` | Organisationseinheit (z.B. `/Vertrieb`) |
| `phones` | Telefonnummern (Array) |
| `organizations` | Abteilung, Jobtitel |

Vollständige Referenz: `references/user-fields.md`

---

## Hinweise

- Neumachung eines Accounts als Admin kann nur ein bestehender Super-Admin
- Umbenennen eines Users dauert bis zu 10 Min. Propagation
- Gelöschte User nur 20 Tage wiederherstellbar
- Passwort: 8–100 ASCII-Zeichen, oder als SHA-1-Hash mit `hashFunction: "SHA-1"`
- API-Rate-Limit: Bei 503-Fehlern → Exponential Backoff
