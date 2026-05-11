#!/bin/bash
# new_openclaw_skill.sh — generate a fresh skill skeleton with multi-instance pattern
# Usage:
#   ./new_openclaw_skill.sh <skill-name> [target-dir]
#
# Creates:
#   <target-dir>/<skill-name>/
#     SKILL.md (with frontmatter, workflow, index)
#     references/hosts.md (Single Source of Truth)
#     references/api.md (template)
#     references/troubleshooting.md (template)
#     scripts/<name>_use.sh (profile switcher)
#     scripts/<name>_call.sh (REST caller)

set -e

NAME="${1:?usage: $0 <skill-name> [target-dir]}"
TARGET="${2:-.}"
SKILL_DIR="$TARGET/$NAME"

# Sanitize: lowercase + dashes
SAFE_NAME=$(echo "$NAME" | tr '[:upper:]' '[:lower:]' | tr ' _' '--')
if [ "$SAFE_NAME" != "$NAME" ]; then
  echo "Note: using sanitized name '$SAFE_NAME' (original was '$NAME')"
  NAME="$SAFE_NAME"
  SKILL_DIR="$TARGET/$NAME"
fi

if [ -e "$SKILL_DIR" ]; then
  echo "ERROR: $SKILL_DIR already exists" >&2
  exit 1
fi

mkdir -p "$SKILL_DIR/references" "$SKILL_DIR/scripts"

# === SKILL.md ===
cat > "$SKILL_DIR/SKILL.md" <<SKILL_EOF
---
name: $NAME
description: TODO Beschreibung mit Trigger-Keywords. Was macht der Skill, wann soll er getriggert werden, was sind alternative Begriffe und Synonyme. Multi-Instance-fähig - Profile in references/hosts.md.
---

# $NAME Skill

## Multi-Instance Workflow

Mehrere Instanzen sind in \`references/hosts.md\` registriert. **Vor jedem Befehl** das passende Profil aktivieren:

\`\`\`bash
source <(scripts/${NAME}_use.sh default)
scripts/${NAME}_use.sh list      # Profile auflisten
scripts/${NAME}_use.sh status    # Aktives Profil zeigen
\`\`\`

**Standort-Erkennung in User-Anfragen:**
- "tu X" → kein Standort → default-Profil
- "auf <alias> tu X" → entsprechendes Profil
- Mehrdeutig → NACHFRAGEN

## Quick Reference

| Aufgabe | Datei |
|---------|-------|
| Profile / Multi-Instance | references/hosts.md |
| API komplett | references/api.md |
| Troubleshooting | references/troubleshooting.md |

## Helper-Scripts

| Script | Zweck |
|--------|-------|
| scripts/${NAME}_use.sh | Profile-Switcher |
| scripts/${NAME}_call.sh | Universal REST-API Caller |

## Standard Workflow

\`\`\`bash
# 1. Profil aktivieren
source <(scripts/${NAME}_use.sh default)

# 2. Status check
scripts/${NAME}_use.sh status

# 3. Calls
scripts/${NAME}_call.sh GET /api/something
\`\`\`

## Troubleshooting

Siehe \`references/troubleshooting.md\` für häufige Fehler und Fixes.
SKILL_EOF

# === references/hosts.md ===
cat > "$SKILL_DIR/references/hosts.md" <<HOSTS_EOF
# $NAME Profile — Multi-Instance Registry

**Single source of truth.** Bei Änderungen NUR HIER.

## Aktuelle Profile

| Alias | HOST | PORT | Token-Env | Standort |
|-------|------|------|-----------|----------|
| **default** ⭐ | TODO | TODO | ${NAME^^}_TOKEN_DEFAULT | TODO |

## Profile-Aktivierung

\`\`\`bash
source <(scripts/${NAME}_use.sh default)

# Nach Aktivierung sind diese env-vars gesetzt:
${NAME^^}_PROFILE
${NAME^^}_HOST
${NAME^^}_PORT
${NAME^^}_URL
${NAME^^}_TOKEN
\`\`\`

## Neuen Endpoint hinzufügen

1. In \`scripts/${NAME}_use.sh\` PROFILES-Block neue Zeilen ergänzen
2. Token in container-env setzen (z.B. \`${NAME^^}_TOKEN_NEUERALIAS\`)
3. Diese Tabelle hier aktualisieren

## Sanity Check

\`\`\`bash
source <(scripts/${NAME}_use.sh default)
curl -sH "Authorization: Bearer \$${NAME^^}_TOKEN" \$${NAME^^}_URL/health
\`\`\`
HOSTS_EOF

# === references/api.md ===
cat > "$SKILL_DIR/references/api.md" <<API_EOF
# $NAME — API Reference

Base-URL: \`\$${NAME^^}_URL\`
Auth: \`Authorization: Bearer \$${NAME^^}_TOKEN\`

## Endpoints

| Method | Path | Zweck |
|--------|------|-------|
| GET | /api/health | Healthcheck |
| GET | /api/... | TODO |
| POST | /api/... | TODO |

## Beispiele

\`\`\`bash
# Healthcheck
curl -sH "Authorization: Bearer \$${NAME^^}_TOKEN" \$${NAME^^}_URL/api/health
\`\`\`
API_EOF

# === references/troubleshooting.md ===
cat > "$SKILL_DIR/references/troubleshooting.md" <<TS_EOF
# $NAME — Troubleshooting

| Symptom | Ursache | Fix |
|---------|---------|-----|
| 401 Unauthorized | Token fehlt/falsch | \`scripts/${NAME}_use.sh status\` prüfen, env-var setzen |
| Connection refused | Service down | \`docker ps\` prüfen, restart |
| Timeout | Network-Issue oder service hängt | Logs prüfen, gateway-URL prüfen |
TS_EOF

# === scripts/<name>_use.sh ===
cat > "$SKILL_DIR/scripts/${NAME}_use.sh" <<USE_EOF
#!/bin/bash
# $NAME Profile Switcher

declare -A HOST PORT TOKEN_VAR LOCATION

# === PROFILES ===
HOST[default]='TODO'
PORT[default]='8080'
TOKEN_VAR[default]='${NAME^^}_TOKEN_DEFAULT'
LOCATION[default]='TODO'

# weitere Profile als auskommentierte Templates:
# HOST[other]='192.168.x.y'
# PORT[other]='8080'
# TOKEN_VAR[other]='${NAME^^}_TOKEN_OTHER'
# LOCATION[other]='Other Location'

DEFAULT_ALIAS='default'
PREFIX='${NAME^^}'

cmd="\${1:-}"
case "\$cmd" in
  list)
    printf '%-12s %-18s %-6s %-25s\n' Alias HOST PORT Standort
    printf '%-12s %-18s %-6s %-25s\n' ---- ---- ---- --------
    for k in "\${!HOST[@]}"; do
      printf '%-12s %-18s %-6s %-25s\n' "\$k" "\${HOST[\$k]}" "\${PORT[\$k]}" "\${LOCATION[\$k]:-}"
    done
    [[ -n "\$DEFAULT_ALIAS" ]] && echo "" && echo "Default: \$DEFAULT_ALIAS"
    ;;
  status)
    var="\${PREFIX}_PROFILE"
    if [[ -n "\${!var:-}" ]]; then
      url_var="\${PREFIX}_URL"
      tok_var="\${PREFIX}_TOKEN"
      echo "Active profile: \${!var}"
      echo "  URL  = \${!url_var}"
      [[ -n "\${!tok_var:-}" ]] && echo "  TOKEN= \${!tok_var:0:8}... (set)" || echo "  TOKEN= MISSING"
    else
      echo "No profile active. Use: source <(\$0 <alias>)"
    fi
    ;;
  exec)
    shift; alias="\${1:?}"; shift
    eval "\$(\$0 \$alias)"; "\$@"
    ;;
  '' | -h | --help)
    echo "Usage: source <(\$0 <alias>)"
    echo "       \$0 list"
    echo "       \$0 status"
    echo "       \$0 exec <alias> CMD"
    echo "Profiles: \${!HOST[@]}"
    ;;
  *)
    alias="\$cmd"
    if [[ -z "\${HOST[\$alias]:-}" ]]; then
      echo "# ERROR unknown profile '\$alias'" >&2; exit 1
    fi
    token_var="\${TOKEN_VAR[\$alias]}"
    token_val="\${!token_var:-}"
    [[ -z "\$token_val" ]] && echo "# WARN: env-var '\$token_var' not set" >&2
    echo "export \${PREFIX}_PROFILE=\$alias"
    echo "export \${PREFIX}_HOST=\${HOST[\$alias]}"
    echo "export \${PREFIX}_PORT=\${PORT[\$alias]}"
    echo "export \${PREFIX}_URL=http://\${HOST[\$alias]}:\${PORT[\$alias]}"
    echo "export \${PREFIX}_TOKEN=\$token_val"
    [[ -n "\${LOCATION[\$alias]:-}" ]] && echo "# location: \${LOCATION[\$alias]}"
    ;;
esac
USE_EOF
chmod +x "$SKILL_DIR/scripts/${NAME}_use.sh"

# === scripts/<name>_call.sh ===
cat > "$SKILL_DIR/scripts/${NAME}_call.sh" <<CALL_EOF
#!/bin/bash
# Universal REST-API Caller for $NAME
# Usage: ./call.sh GET /api/path  or  POST /api/path '{"json":"body"}'

set -e
PREFIX='${NAME^^}'
url_var="\${PREFIX}_URL"
tok_var="\${PREFIX}_TOKEN"

[[ -n "\${!url_var:-}" ]] || { echo "ERROR: env \$url_var not set. Run: source <(./${NAME}_use.sh <alias>)" >&2; exit 2; }
[[ -n "\${!tok_var:-}" ]] || { echo "ERROR: env \$tok_var not set" >&2; exit 2; }

METHOD="\${1:-GET}"
PATH_="\${2:?path required}"
DATA="\${3:-}"

CURL=(curl -sS -H "Authorization: Bearer \${!tok_var}" -H "Content-Type: application/json" -X "\$METHOD" "\${!url_var}\${PATH_}")
[ -n "\$DATA" ] && CURL+=(-d "\$DATA")
"\${CURL[@]}"
echo
CALL_EOF
chmod +x "$SKILL_DIR/scripts/${NAME}_call.sh"

# === Validation ===
echo "Skeleton created:"
ls -la "$SKILL_DIR/"
echo
ls -la "$SKILL_DIR/references/"
echo
ls -la "$SKILL_DIR/scripts/"
echo
echo "Next steps:"
echo "  1. Edit $SKILL_DIR/SKILL.md — fill in description with trigger keywords"
echo "  2. Edit $SKILL_DIR/references/hosts.md — add real HOST/PORT/TOKEN env name"
echo "  3. Edit $SKILL_DIR/scripts/${NAME}_use.sh — fill PROFILES block"
echo "  4. Add references for each major topic"
echo "  5. Add scripts for common operations"
echo "  6. Test: source <($SKILL_DIR/scripts/${NAME}_use.sh default)"
echo "  7. Deploy: see references/deployment.md in skill-creator skill"
