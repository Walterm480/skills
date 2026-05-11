# Full Example: home-assistant Skill

Praxis-Beispiel für einen umfangreichen Skill der einem Agent ALLES zu Home Assistant ermöglicht.

## Struktur

```
home-assistant/
├── SKILL.md                          (5 KB - main + workflow + index)
├── references/
│   ├── hosts.md                       ← Single Source of Truth (Multi-Instance)
│   ├── api.md                         (REST API komplett)
│   ├── automations.md                 (Trigger/Conditions/Actions Cookbook)
│   ├── templates.md                   (Jinja2 mit Beispielen)
│   ├── helpers-and-ui.md              (input_*, scenes, scripts, lovelace)
│   ├── yaml-config.md                 (configuration.yaml splits, mqtt, sensors)
│   ├── notifications.md               (mobile_app, telegram, email, TTS)
│   ├── websocket.md                   (Helpers anlegen, areas, devices, live events)
│   ├── addons-integrations.md         (HACS, custom components)
│   └── ops.md                         (Logs, backups, updates, diagnose)
└── scripts/
    ├── ha_use.sh                      ← Profile-Switcher (multi-instance)
    ├── ha_call.sh                     (Universal REST caller)
    ├── ha_explore.sh                  (state-Übersicht filterbar)
    ├── ha_ws.py                       (WebSocket helper)
    └── ha_create_automation.py        (YAML/JSON → Automation + reload)
```

## Key-Entscheidungen

### 1. Description — viele Trigger-Keywords

```yaml
description: Vollumfängliche Steuerung und Konfiguration von Home Assistant Instanzen. Verwende diesen Skill für ALLE Home-Assistant-Aufgaben - Geräte schalten, Status abfragen, Automationen erstellen oder bearbeiten, Scripts schreiben, Helpers anlegen, Lovelace-Dashboards anpassen, Templates schreiben, Add-Ons verwalten, Integrationen konfigurieren, Notifications einrichten, Voice-Assist konfigurieren, Backups, Logs analysieren. Multi-HA-fähig - Profile in references/hosts.md.
```

→ LLM erkennt das anhand vieler Trigger-Wörter ("Steuern, schalten, Status, Automation, Lovelace, ...").

### 2. SKILL.md mit Index zu references/

Statt 30 KB SKILL.md mit allem drin: **1 Index-Page** + 9 Topic-Files. LLM lädt nur was er gerade braucht.

```markdown
| Aufgabe | Datei |
|---------|-------|
| REST-API komplett | references/api.md |
| Automationen | references/automations.md |
| Templates / Jinja2 | references/templates.md |
| ...
```

### 3. Multi-Instance Pattern (siehe `multi-instance-pattern.md`)

`references/hosts.md` als Profile-Tabelle mit Aliases (mac/pi/buero), `scripts/ha_use.sh` als Switcher.

In allen Beispielen `${HA_URL}` und `${HA_TOKEN}` statt hardcoded.

### 4. Workflow-Anweisung am Anfang von SKILL.md

```markdown
## Multi-HA Workflow

**Vor jedem Befehl** das passende Profil aktivieren:

source <(scripts/ha_use.sh mac)

**Standort-Erkennung in User-Anfragen:**
- "Schalte das Wohnzimmerlicht aus" → kein Standort → default
- "Auf dem Pi die Sensoren prüfen" → pi
- Bei Mehrdeutigkeit → NACHFRAGEN
```

### 5. Pre-flight checks im Skill dokumentieren

```markdown
## Diagnose vor jeder Änderung

# 0. Profil prüfen
scripts/ha_use.sh status

# 1. Check connection
curl -sH "Authorization: Bearer $HA_TOKEN" $HA_URL/api/ | jq .

# 2. Check entity exists
curl -sH "Authorization: Bearer $HA_TOKEN" \
  $HA_URL/api/states/<entity_id> | jq .state
```

### 6. Concrete Examples

Jede references-Datei enthält **copy-paste-fertige** Snippets, KEINE abstrakten Beschreibungen.

❌ "You can call the API to control devices."
✅ Konkretes curl-Statement mit allen Header und expected response.

### 7. Script-Konventionen

- `set -e` in bash für fail-fast
- env-vars mit `:?error message` falls nötig
- `--help` als minimum
- Exit codes konsistent (0/1/2/3)

### 8. Troubleshooting-Section

```markdown
| Symptom | Ursache | Loesung |
|---------|---------|---------|
| 404 Not Found | Endpoint pruefen | korrekt: /v1/audio/transcriptions |
| Connection reset | Container laedt noch | warten + retry |
| 422 bei TTS | falsche voice-ID | nur die 3 oben gelisteten |
```

## Was diesen Skill auf Top-Niveau macht

| Aspekt | Implementation |
|--------|----------------|
| **Vollständigkeit** | Alle wichtigen HA-Bereiche abgedeckt (REST/WS, automations, templates, helpers, ui, yaml, notifications, addons, ops) |
| **Resilience** | env-vars, Multi-Instance, fail-fast Validierung |
| **Maintainability** | Single Source of Truth (hosts.md), profile-switcher, keine hardcoded values |
| **Operability** | Helper-Scripts statt langer curl-Strings, idempotent wo möglich |
| **Discoverability** | LLM-friendly description, refs/index, concrete examples |
| **Safety** | Pre-flight checks, validation vor destructive operations, backup-pattern |

## Vorgehen beim Bauen

1. **Domain identifizieren**: Was muss der Skill alles können?
2. **Endpoints sammeln**: APIs, SSH, CLI, files, ports
3. **Multi-instance check**: Gibt's >1 Endpoint? → hosts.md + profile-switcher
4. **Index-Tabelle bauen**: SKILL.md skeleton mit "wo finde ich was"
5. **Pro Topic eine reference**: `topic.md` mit copy-paste Beispielen
6. **Scripts schreiben**: bash + python wrappers mit env-vars
7. **Pre-flight + Troubleshooting** dokumentieren
8. **Test-Install** auf einem Bot (red oder hermes), mit `openclaw skills info` verify
9. **Iteration**: bei Fehlern fix, retest

Siehe **`references/openclaw-format.md`** für die format-Pflichtteile und Pitfalls.
