---
name: workspace-audit
description: Scannt den openclaw workspace nach veralteten Referenzen - alte IPs, tote Modelle, geloeschte Container, exposed Passwoerter, defekte Pfade. Generiert Report mit Schweregrad-Klassifizierung. Optional auto-fix mit Backups. Verwende diesen Skill regelmaessig (z.B. monatlich oder nach groesseren Infrastruktur-Aenderungen) um sicherzustellen dass die Workspace-Memory-Files (AGENTS.md, USER.md, MEMORY.md, TOOLS.md, OPENCLAW_REFERENCE.md, marketing-Verzeichnisse, etc.) konsistent zur aktuellen Realitaet sind. Patterns sind konfigurierbar via references/inventory-patterns.md.
---

# workspace-audit Skill

Audit-Tool fuer openclaw-workspaces. Findet veralteten Content in MD-Files und kann ihn optional fixen.

## Wann benutzen

- Nach groesseren Infra-Aenderungen (IP-Wechsel, neue Container, Modell-Migration)
- Monatlich als Gesundheits-Check
- Vor wichtigen Operationen (verifizieren dass das LLM aktuelle Refs hat)
- Bei Halluzinations-Verdacht (oft sind veraltete TOOLS.md/MEMORY.md die Ursache)
- Nach Sicherheits-Audit (Passwoerter im Klartext finden)

## Schnellstart

```bash
# Dry-run Report (default)
python3 ~/.openclaw/skills/workspace-audit/scripts/audit_workspace.py

# Anderer Workspace-Pfad
python3 ~/.openclaw/skills/workspace-audit/scripts/audit_workspace.py --workspace /other/path

# Auto-fix mit Confirmations
python3 ~/.openclaw/skills/workspace-audit/scripts/audit_workspace.py --fix

# JSON-Output (fuer Weiterverarbeitung)
python3 ~/.openclaw/skills/workspace-audit/scripts/audit_workspace.py --json
```

## Output-Beispiel

```
================ workspace-audit ================
Workspace: /root/.openclaw/workspace
Files scanned: 67

🔴 HIGH (3 findings)
  TOOLS.md:90  → '192.168.80.109' = old llm2 (existed?)
  TOOLS.md:92  → 'walterrog'      = exposed password
  TOOLS.md:93  → '192.168.80.118' = old llm host

🟡 MEDIUM (4 findings)
  USER.md:13         → '192.168.80.102' = old HA host
  MEMORY.md:5        → 'http://192.168.80.118:8188' = old ComfyUI
  OPENCLAW_REFERENCE.md:143 → 'nemotron-49b' = unused model
  os/05_tech_stack.md:21 → 'Nemotron 49B' = unused model

🟢 OK (54 files clean)
================
Run with --fix to apply replacements interactively.
```

## Konfiguration

Patterns sind in `references/inventory-patterns.md` dokumentiert und im Script unter `DEFAULT_STALE_PATTERNS` als Python-dict.

Eigene Patterns lokal hinzufuegen: `~/.openclaw/workspace/.workspace-audit-config.json`:

```json
{
  "ip_addresses": {
    "10.0.0.5": "old VPN-gateway"
  },
  "models": {
    "llama-2-7b": "ersetzt durch llama-3"
  }
}
```

Diese werden mit den Defaults gemerged.

## Was als veraltet gilt

Siehe `references/inventory-patterns.md` fuer die volle Liste. Kategorien:

- **IPs**: alte Hosts die ersetzt wurden (mit hint zur neuen)
- **Modelle**: nicht-mehr-laufende oder deprecated LLMs
- **Container-Namen**: geloeschte oder umbenannte Container
- **Credentials**: Klartext-Passwoerter (heuristisch via regex)
- **Pfade**: Refs zu Verzeichnissen die nicht mehr existieren

## Fix-Modus

Mit `--fix` wird interaktiv durchgegangen:

```
TOOLS.md:90  → '192.168.80.109' (old llm2)
  Suggestion: remove line oder replace with '192.168.80.205' (current llm)?
  [r]eplace / [d]elete-line / [s]kip / [q]uit ?
```

Vor jeder Aenderung wird ein Backup angelegt (`<file>.bak.<timestamp>`).

## Subagenten-Tipp

Bei vielen Findings → spawn deep agent fuer interaktiven Fix-Workflow:
```
🔬 Deep Agent gestartet: workspace-audit fix-Modus.
   Geht 7 Files durch, fragt vor jeder Aenderung. Dauert ~5 Min.
```

## Erweitern

Neue Patterns zu `references/inventory-patterns.md` und ins Script-Dict eintragen — keine Schema-Aenderung noetig.
