---
name: firebase-hosting
description: Erstelle und deploye statische Webseiten auf Firebase Hosting. Benutze diesen Skill wenn der Benutzer eine Webseite deployen, online stellen, auf Firebase hosten oder aktualisieren möchte. Auch für Custom Domain Setup, Webseiten-Updates und neue Deployments.
---

# Firebase Hosting Skill

Deploye statische Webseiten (HTML/CSS/JS) auf Firebase Hosting via Service Account.

## Konfiguration

- **Service Account**: `/root/.openclaw/workspace/.google_service_account.json`
- **Firebase CLI**: vorinstalliert (`firebase --version`)
- **Standard-Projekt**: `skilful-rite-491314-g3`
- **Live-URL**: https://skilful-rite-491314-g3.web.app
- **Custom Domain**: s-engineering.ch (noch einzurichten)

## Voraussetzungen (einmalig — bereits erledigt für s-engineering.ch)

Für ein neues Projekt:
1. Google Cloud Projekt anlegen
2. Service Account mit Bearbeiter-Rolle
3. Firebase zum Projekt hinzufügen: [console.firebase.google.com](https://console.firebase.google.com)
4. Firebase Hosting API aktivieren
5. `.firebaserc` und `firebase.json` anlegen (siehe unten)

## Projektstruktur

```
mein-projekt/
├── firebase.json       ← Firebase-Konfiguration
├── .firebaserc         ← Projekt-Zuordnung
└── public/
    └── index.html      ← Webseite
```

### firebase.json
```json
{
  "hosting": {
    "public": "public",
    "ignore": ["firebase.json", "**/.*", "**/node_modules/**"],
    "headers": [
      {
        "source": "**",
        "headers": [
          {"key": "Cache-Control", "value": "public, max-age=3600"}
        ]
      }
    ]
  }
}
```

### .firebaserc
```json
{
  "projects": {
    "default": "PROJEKT-ID"
  }
}
```

## Deploy

```bash
cd /pfad/zum/projekt
GOOGLE_APPLICATION_CREDENTIALS=/root/.openclaw/workspace/.google_service_account.json \
  firebase deploy --only hosting --project PROJEKT-ID
```

### s-engineering.ch deployen
```bash
cd /root/.openclaw/workspace/s-engineering-website
GOOGLE_APPLICATION_CREDENTIALS=/root/.openclaw/workspace/.google_service_account.json \
  firebase deploy --only hosting --project skilful-rite-491314-g3
```

## Webseite aktualisieren

1. HTML/CSS in `public/index.html` bearbeiten
2. Deploy-Befehl ausführen
3. Live in ~30 Sekunden

## Custom Domain / Subdomain einrichten (vollautomatisch)

Voraussetzung: Wildcard DNS `*.s-engineering.ch → 199.36.158.100` ist gesetzt (bereits erledigt).

```bash
# Neue Subdomain hinzufügen — kein manuelles Eingreifen nötig
python3 ~/.openclaw/skills/firebase-hosting/scripts/add_custom_domain.py <domain> <site-id> [project-id]

# Beispiele:
python3 ~/.openclaw/skills/firebase-hosting/scripts/add_custom_domain.py shop.s-engineering.ch skilful-rite-491314-g3
python3 ~/.openclaw/skills/firebase-hosting/scripts/add_custom_domain.py blog.s-engineering.ch blog-s-engineering skilful-rite-491314-g3
```

### Korrekte API-URL (wichtig!)
```
POST https://firebasehosting.googleapis.com/v1beta1/projects/{project}/sites/{site}/customDomains?customDomainId={domain}
```
Body: `{}` — der Domain-Name kommt als Query-Parameter, NICHT im Body!

### Neue Site + Domain komplett neu erstellen
```bash
# 1. Neue Firebase Site anlegen
firebase hosting:sites:create <site-id> --project skilful-rite-491314-g3

# 2. .firebaserc targets ergänzen (neuen Eintrag in "hosting" hinzufügen)

# 3. firebase.json neuen hosting-Block hinzufügen

# 4. Deployen
bash ~/.openclaw/skills/firebase-hosting/scripts/deploy.sh

# 5. Domain verknüpfen
python3 ~/.openclaw/skills/firebase-hosting/scripts/add_custom_domain.py <domain> <site-id>
```

## Firebase Hosting API direkt

Token holen:
```python
from google.oauth2 import service_account
import google.auth.transport.requests

creds = service_account.Credentials.from_service_account_file(
    '/root/.openclaw/workspace/.google_service_account.json',
    scopes=['https://www.googleapis.com/auth/cloud-platform', 'https://www.googleapis.com/auth/firebase']
)
creds.refresh(google.auth.transport.requests.Request())
token = creds.token
```

Sites auflisten:
```bash
curl -s -H "Authorization: Bearer $TOKEN" \
  "https://firebasehosting.googleapis.com/v1beta1/projects/skilful-rite-491314-g3/sites"
```

## Deployment-Checkliste

- [ ] `public/index.html` vorhanden
- [ ] `firebase.json` vorhanden
- [ ] `.firebaserc` mit korrekter Projekt-ID
- [ ] Service Account hat Bearbeiter-Rolle im Projekt
- [ ] Firebase Hosting API aktiviert
- [ ] Firebase Projekt verknüpft (console.firebase.google.com)
