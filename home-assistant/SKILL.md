---
name: home-assistant
description: Vollumfängliche Steuerung und Konfiguration von Home Assistant Instanzen. Verwende diesen Skill für ALLE Home-Assistant-Aufgaben - Geräte schalten, Status abfragen, Automationen erstellen oder bearbeiten, Scripts schreiben, Helpers anlegen, Lovelace-Dashboards anpassen, Templates schreiben, Add-Ons verwalten, Integrationen konfigurieren, Notifications einrichten, Voice-Assist konfigurieren, Backups, Logs analysieren. Multi-HA-fähig - Profile in references/hosts.md.
---

# Home Assistant Skill — Multi-Instance

## Multi-HA Workflow

Mehrere HA-Instanzen sind in `references/hosts.md` registriert. **Vor jedem Befehl** das passende Profil aktivieren:

```bash
# Profile listen
scripts/ha_use.sh list

# Aktuelles Profil anzeigen
scripts/ha_use.sh status

# Profil aktivieren (env-vars setzen)
source <(scripts/ha_use.sh mac)
source <(scripts/ha_use.sh pi)
source <(scripts/ha_use.sh buero)

# Einmalbefehl mit Profil ohne env zu modifizieren
scripts/ha_use.sh exec mac scripts/ha_call.sh GET /api/states/light.wohnzimmer
```

**Standort-Erkennung in User-Anfragen:**
- "Schalte das Wohnzimmerlicht aus" → kein expliziter Standort → **default-Profil** verwenden
- "Auf dem Pi die Sensoren prüfen" → `pi`
- "Im Büro die Heizung" → `buero`
- Wenn mehrere Profile registriert UND Standort unklar → **NACHFRAGEN**

Alle Beispiele in `references/*.md` und alle Skripte nutzen `${HA_URL}`, `${HA_TOKEN}` etc. — diese werden durch `ha_use.sh` automatisch gesetzt.

## Hosts und Zugriff

Single Source of Truth: **`references/hosts.md`** — Profile-Tabelle.

Aktuelle env-vars nach Profil-Aktivierung:

| Variable | Wert |
|----------|------|
| `HA_PROFILE` | Aktiver Profil-Alias |
| `HA_HOST` | IP/Hostname |
| `HA_PORT` | API-Port |
| `HA_URL` | `http://${HA_HOST}:${HA_PORT}` |
| `HA_TOKEN` | Long-Lived Access Token |
| `HA_SSH_USER` | SSH-User (falls SSH konfiguriert) |
| `HA_SSH_KEY` | SSH-Key-Pfad |
| `HA_CONFIG_DIR` | HA-Config-Dir auf Host (für SSH-Edits) |

## Authentication

Long-Lived Access Token in HA-UI: **Profil → Sicherheit → Langlebige Zugriffstoken**

```bash
# In jeder API-Anfrage:
-H "Authorization: Bearer ${HA_TOKEN}"
-H "Content-Type: application/json"
```

## Quick Reference - was wo nachlesen

| Aufgabe | Datei |
|---------|-------|
| **Profile / Multi-HA-Setup** | `references/hosts.md` |
| REST-API komplett (states, services, config) | `references/api.md` |
| WebSocket-API (config schreiben, live events) | `references/websocket.md` |
| Automationen (trigger, conditions, actions, examples) | `references/automations.md` |
| Templates / Jinja2 | `references/templates.md` |
| Helpers + Lovelace Dashboards | `references/helpers-and-ui.md` |
| YAML configuration.yaml | `references/yaml-config.md` |
| Notifications (Mobile, Email, Telegram, etc.) | `references/notifications.md` |
| Add-Ons + Integrations + HACS | `references/addons-integrations.md` |
| Backup, Logs, Diagnostics | `references/ops.md` |

## Helper-Scripts (in scripts/)

| Script | Zweck |
|--------|-------|
| `scripts/ha_use.sh` | Profile-Switcher (multi-HA) |
| `scripts/ha_call.sh` | Universal REST-API Caller |
| `scripts/ha_explore.sh` | State-Übersicht (alle entities oder per domain/filter) |
| `scripts/ha_ws.py` | WebSocket-Helper (für Helpers, Areas, Devices) |
| `scripts/ha_create_automation.py` | Automation aus YAML/JSON anlegen + reload |

## Standard Workflow

### 1. Profil aktivieren
```bash
source <(scripts/ha_use.sh mac)
```

### 2. Status abfragen
```bash
scripts/ha_call.sh GET /api/states/light.wohnzimmer
# oder direkt:
curl -sH "Authorization: Bearer $HA_TOKEN" \
  $HA_URL/api/states/light.wohnzimmer
```

### 3. Service aufrufen (Gerät schalten)
```bash
curl -sX POST -H "Authorization: Bearer $HA_TOKEN" \
  -H "Content-Type: application/json" \
  -d '{"entity_id": "light.wohnzimmer", "brightness_pct": 50}' \
  $HA_URL/api/services/light/turn_on
```

### 4. Alle entities listen + filtern
```bash
scripts/ha_explore.sh light wohnzimmer
```

### 5. Automation erstellen via API
```bash
scripts/ha_create_automation.py my_unique_id /path/to/auto.yaml
```

### 6. YAML direkt editieren (via SSH)
Wenn API-Methode nicht reicht (z.B. globale Templates, Sensor-Config):
```bash
ssh -i $HA_SSH_KEY $HA_SSH_USER@$HA_HOST "cat $HA_CONFIG_DIR/configuration.yaml"
# Editieren und HA reload nach Änderung:
curl -sX POST -H "Authorization: Bearer $HA_TOKEN" \
  $HA_URL/api/services/homeassistant/reload_core_config
```

## Wichtigste Service-Domains (Cheatsheet)

| Domain | Häufige Services |
|--------|------------------|
| `light` | turn_on, turn_off, toggle (mit `brightness_pct`, `rgb_color`, `color_temp`) |
| `switch` | turn_on, turn_off, toggle |
| `climate` | set_temperature, set_hvac_mode, set_fan_mode |
| `media_player` | play_media, pause, volume_set, media_next_track |
| `cover` | open_cover, close_cover, set_cover_position |
| `lock` | lock, unlock |
| `automation` | trigger, turn_on, turn_off, reload |
| `script` | turn_on (= run), turn_off (= stop) |
| `scene` | turn_on (= activate) |
| `notify` | mobile_app_*, telegram, persistent_notification |
| `homeassistant` | turn_on, turn_off, restart, reload_core_config, check_config |
| `input_boolean`/`input_number`/`input_text`/`input_datetime` | turn_on, set_value |
| `tts` | speak, google_translate_say, cloud_say |

## Diagnose vor jeder Änderung

```bash
# 0. Profil prüfen
scripts/ha_use.sh status

# 1. Check connection
curl -sH "Authorization: Bearer $HA_TOKEN" $HA_URL/api/ | jq .

# 2. Check entity exists
curl -sH "Authorization: Bearer $HA_TOKEN" \
  $HA_URL/api/states/<entity_id> | jq .state

# 3. Check available services for domain
curl -sH "Authorization: Bearer $HA_TOKEN" \
  $HA_URL/api/services | jq '.[] | select(.domain=="light")'

# 4. Validate config before applying YAML changes
curl -sX POST -H "Authorization: Bearer $HA_TOKEN" \
  $HA_URL/api/services/homeassistant/check_config
```

## Bei Problemen

- `references/ops.md` - Logs lesen, Service-Status, Backups, Recovery
- HA-Log direkt: `curl -sH "Authorization: Bearer $HA_TOKEN" $HA_URL/api/error_log | tail -100`
- HA-State-Page (UI): `$HA_URL/developer-tools/state`
- HA-Service-Page (UI): `$HA_URL/developer-tools/service`
- HA-Template-Page (UI): `$HA_URL/developer-tools/template`
