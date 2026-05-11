# HA Profile — Multi-Instance Registry

**Diese Datei ist die einzige Wahrheit für alle HA-Instanzen.** Wenn etwas wechselt, NUR HIER aktualisieren.

## Aktuelle Profile

| Alias | HA_HOST | HA_PORT | Token-Env | Standort | SSH? |
|-------|---------|---------|-----------|----------|------|
| **mac** ⭐ default | 192.168.80.102 | 8123 | HA_TOKEN_MAC | Walter Wohnung | vitali@HOST mit ~/.ssh/id_vllm_to_mac |

Weitere Profile (in `scripts/ha_use.sh` PROFILES-Block aktivieren):
- `pi` — geplant für Test-Pi
- `buero` — geplant für Büro

## Profil aktivieren

```bash
# Aliasweise: alle env-vars für gewähltes Profil setzen
source <(scripts/ha_use.sh mac)

# Verfügbare Profile listen
scripts/ha_use.sh list

# Aktuelles Profil anzeigen
scripts/ha_use.sh status

# In einem Befehl mit Profil ausführen (ohne env zu modifizieren)
scripts/ha_use.sh exec mac scripts/ha_call.sh GET /api/states/light.wohnzimmer
```

Nach `source` setzen sich folgende env-vars:

```bash
HA_PROFILE=<alias>
HA_HOST=<ip>
HA_PORT=<port>
HA_URL=http://${HA_HOST}:${HA_PORT}
HA_TOKEN=<token aus profil-spezifischer var>
HA_SSH_USER=<user>          # falls SSH konfiguriert
HA_SSH_KEY=<pfad>           # falls SSH konfiguriert
HA_CONFIG_DIR=<dir on host> # falls SSH konfiguriert
```

## Tokens (Long-Lived Access Tokens)

Pro HA in deren Web-UI: **Profil → Sicherheit → Langlebige Zugriffstoken**

Token-Storage-Pattern:
- Container-env (für red und hermes): pro Profil eine env-var
  - `HA_TOKEN_MAC`, `HA_TOKEN_PI`, etc.
- Setzen in `/home/walter/red/.env` (für red)
- Reine env-Variable, NIEMALS in Skill-files committed

## Workflow für Voice/Text-Anfragen

1. **User-Nachricht analysieren**: erwähnt der User einen Standort/Alias?
   - "Schalte Wohnzimmerlicht aus" → kein Alias → default (mac)
   - "Im Büro die Heizung" → buero
   - "Auf Pi die Sensoren" → pi
2. Wenn unklar bei mehreren registrierten Profilen → **nachfragen**!
3. Vor jedem API-Call: `source <(scripts/ha_use.sh <alias>)`
4. Dann normale Calls — alle Skripte und Beispiele in `references/*.md` nutzen `${HA_URL}`, `${HA_TOKEN}` etc.

## Neuen HA hinzufügen

1. In `scripts/ha_use.sh` im PROFILES-Block die Zeilen für den neuen Alias unkommentieren oder ergänzen:
   ```bash
   HA_HOST[neualias]='192.168.x.y'
   HA_PORT[neualias]='8123'
   TOKEN_VAR[neualias]='HA_TOKEN_NEUALIAS'
   LOCATION[neualias]='Beschreibung'
   # optional SSH:
   SSH_USER[neualias]='user'
   SSH_KEY[neualias]='~/.ssh/key'
   CONFIG_DIR[neualias]='/path/to/homeassistant'
   ```
2. Token erstellen, env-var setzen (z.B. `HA_TOKEN_NEUALIAS`)
3. Diese Tabelle hier aktualisieren
4. `scripts/ha_use.sh list` und `scripts/ha_use.sh new-alias` testen

## Quick Sanity Check

```bash
source <(scripts/ha_use.sh mac)
curl -sH "Authorization: Bearer $HA_TOKEN" $HA_URL/api/ | jq .message
```
