# Server Registry

Bekannte Server von Walter. Hier eintragen wenn neue Server hinzukommen.

## Aktive Server

| Alias | Host / IP | User | Key | Notizen |
|-------|-----------|------|-----|---------|
| homeassistant | 192.168.80.102 | - | - | Home Assistant Server, lokal |

## SSH Key Pfade

Keys liegen unter: `/root/.openclaw/workspace/.ssh/`

## Hinweise

- Beim ersten Verbinden: StrictHostKeyChecking=no verwenden
- Für Produktion: immer Key-Auth, nie Passwort
- Nach Docker-Installation: User zur docker-Gruppe hinzufügen (`usermod -aG docker $USER`)
