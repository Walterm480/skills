# Multi-Instance Pattern — Skills mit mehreren Endpoints

Wenn ein Skill mehrere Endpoints / Instanzen / Standorte ansprechen kann (z.B. mehrere HA-Server, mehrere DBs, mehrere LLM-Provider), nutze **diesen Pattern** um nicht hardcoded zu werden.

## Single Source of Truth: `references/hosts.md`

Eine Datei mit ALLEN Instanzen als Profil-Tabelle:

```markdown
# Profile-Tabelle

| Alias | HOST | PORT | Token-Env | Standort |
|-------|------|------|-----------|----------|
| **mac** ⭐ default | 192.168.x.y | 8123 | HA_TOKEN_MAC | Wohnung |
| pi | 192.168.x.z | 8123 | HA_TOKEN_PI | Test |
| buero | 10.0.x.y | 8123 | HA_TOKEN_BUERO | Büro |
```

Diese Datei ist die EINZIGE Stelle wo IPs/Hosts/Tokens-Namen stehen. Alle anderen references nutzen `${HOST}`, `${URL}` etc. als Bash-Variable-Form.

## Profile-Switcher: `scripts/<skill>_use.sh`

Ein bash-script das env-vars für ein gewähltes Profil setzt. Pattern:

```bash
#!/bin/bash
# === PROFILES ===
declare -A HOST PORT TOKEN_VAR LOCATION

HOST[mac]='192.168.x.y'; PORT[mac]='8123'; TOKEN_VAR[mac]='X_TOKEN_MAC'
LOCATION[mac]='Wohnung'

# weitere Profile...
DEFAULT_ALIAS='mac'

# === SUBCOMMANDS ===
cmd="${1:-}"

case "$cmd" in
  list)
    # Tabelle aller Profile drucken
    ;;
  status)
    # Aktives Profil anzeigen ($X_PROFILE)
    ;;
  exec)
    # source profile, run command, exit
    shift; alias="$1"; shift
    eval "$($0 $alias)"; "$@"
    ;;
  *)
    # Profil-Aktivierung: env-export-Statements ausgeben
    alias="$cmd"
    [[ -z "${HOST[$alias]:-}" ]] && { echo "# unknown $alias"; exit 1; }
    token_var="${TOKEN_VAR[$alias]}"
    echo "export X_PROFILE=$alias"
    echo "export X_HOST=${HOST[$alias]}"
    echo "export X_PORT=${PORT[$alias]}"
    echo "export X_URL=http://${HOST[$alias]}:${PORT[$alias]}"
    echo "export X_TOKEN=${!token_var:-}"
    ;;
esac
```

## Verwendung im Skill

```bash
# 1. Profil aktivieren — env-vars sind dann gesetzt
source <(scripts/<skill>_use.sh mac)

# 2. Alle weiteren calls nutzen $X_URL, $X_TOKEN etc.
curl -sH "Authorization: Bearer $X_TOKEN" $X_URL/api/something

# 3. Liste der Profile
scripts/<skill>_use.sh list

# 4. Status (welches Profil aktiv?)
scripts/<skill>_use.sh status

# 5. Einmalbefehl ohne env-pollution
scripts/<skill>_use.sh exec mac scripts/something.sh ...
```

## In references/*.md alle Beispiele als Variablen

**FALSCH** (hardcoded):
```bash
curl http://192.168.80.102:8123/api/states
```

**RICHTIG** (variable):
```bash
curl $HA_URL/api/states
# oder
curl http://${HA_HOST}:${HA_PORT}/api/states
```

## Skill-description anpassen

Im SKILL.md frontmatter den Multi-Instance-Aspekt erwähnen:

```yaml
description: Vollumfängliche Steuerung von <Service>. Multi-Instance-fähig - Profile in references/hosts.md. Vor jeder Anfrage Profil prüfen oder default verwenden.
```

## Workflow-Anweisung im SKILL.md

Eine prominente Sektion für das LLM:

```markdown
## Multi-Instance Workflow

**Vor jedem Befehl** das passende Profil aktivieren:

1. User-Anfrage analysieren: erwähnt sie einen Standort/Alias?
   - Standort genannt → das passende Profil
   - Standort unklar bei mehreren registrierten Profilen → NACHFRAGEN
   - Kein Standort genannt → default-Profil

2. `source <(scripts/<skill>_use.sh <alias>)` ausführen

3. Normale calls — alle Beispiele in references/* nutzen ${X_URL}, ${X_TOKEN}
```

## Token-Storage Pattern

Tokens NIEMALS im Skill committen. Stattdessen:

```bash
# In container's .env file:
SKILL_TOKEN_MAC=eyJh...
SKILL_TOKEN_PI=eyJh...

# Die env-vars sind dann im container verfügbar
# scripts/<skill>_use.sh liest TOKEN_VAR[$alias]='SKILL_TOKEN_MAC' und löst über $! auf:
token_val="${!token_var:-}"
```

## Vorteile

- ✅ Hosts wechseln → nur hosts.md updaten
- ✅ Token rotiert → nur env-var ändern
- ✅ Neue Instanz → nur ha_use.sh PROFILES + hosts.md erweitern
- ✅ Keine versehentlichen credentials in skills committed
- ✅ Switching zwischen Instanzen testbar (`exec` subcommand)

## Realer Use-Case

Siehe **`references/full-example-home-assistant.md`** für ein komplettes Multi-Instance-Skill (HA mac/pi/buero).
