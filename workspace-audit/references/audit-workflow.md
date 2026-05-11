# audit-workflow.md

Wie der workspace-audit-Skill typischerweise eingesetzt wird.

## Standard-Workflow (Dry-Run + Reaktion)

```bash
# 1. Audit laufen lassen
python3 ~/.openclaw/skills/workspace-audit/scripts/audit_workspace.py

# 2. Output anschauen, entscheiden was wichtig ist

# 3a. Wenn alles ok / nur ein paar Findings → manuell fixen mit Editor
# 3b. Wenn viele Findings → interaktiver Fix-Modus
python3 ~/.openclaw/skills/workspace-audit/scripts/audit_workspace.py --fix

# 4. Re-audit zur Verifikation
python3 ~/.openclaw/skills/workspace-audit/scripts/audit_workspace.py
```

## Multi-Workspace (red + blue + hermes)

```bash
for ws in /root/.openclaw/workspace /home/walter/blue/dotopenclaw/workspace /opt/hermes_anton/data; do
  echo "=== $ws ==="
  python3 ~/.openclaw/skills/workspace-audit/scripts/audit_workspace.py --workspace "$ws"
done
```

Achtung: muss aus passendem Container heraus laufen, da Pfade containerintern unterschiedlich sein koennen.

## Cron / scheduled

Beispiel: monatlicher Audit als Telegram-Bericht:

```bash
# In ~/.openclaw/cron/monthly-audit.sh
#!/bin/bash
REPORT=$(python3 ~/.openclaw/skills/workspace-audit/scripts/audit_workspace.py)
echo "$REPORT" | openclaw send telegram --user walter --md
```

Cron-Eintrag (siehe schedule-skill):
```
openclaw cron add monthly "0 9 1 * *" "bash ~/.openclaw/cron/monthly-audit.sh"
```

## Bei Halluzinations-Verdacht

Wenn red/blue Halluzinationen ueber das Setup haben (z.B. "ich greife auf 192.168.80.118 zu"):

1. Audit laufen lassen — wenn alte IP gefunden, das ist die Quelle
2. Fix-Modus oder manuell ersetzen
3. red restart: `docker restart openclaw_red`

## JSON-Output fuer Tooling

```bash
python3 ~/.openclaw/skills/workspace-audit/scripts/audit_workspace.py --json > /tmp/audit.json

# z.B. nur high-severity
jq '.findings[] | select(.severity=="HIGH")' /tmp/audit.json
```

Schema:
```json
{
  "workspace": "/root/.openclaw/workspace",
  "scanned_files": 67,
  "findings": [
    {
      "file": "TOOLS.md",
      "line": 90,
      "severity": "HIGH",
      "category": "credentials",
      "match": "walterrog",
      "hint": "exposed password — use env var",
      "suggested_replacement": null
    }
  ],
  "summary": {"HIGH": 3, "MEDIUM": 4, "OK_files": 54}
}
```

## Vorsicht bei `--fix`

- IMMER vor dem ersten Lauf einen Backup-Snapshot des workspace machen
- Fix legt zwar `.bak.<TS>` an, aber bei vielen Files ist Wiederherstellung umstaendlich
- Bei Production-Bots: erst Dry-Run, manuell pruefen, dann gezielt fixen
