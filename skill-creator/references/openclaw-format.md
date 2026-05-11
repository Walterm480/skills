# OpenClaw Skill Format — verbindlich

Skills für openclaw-basierte Agenten (red, hermes, anton, blue).

## Folder Structure

```
<skill-name>/
├── SKILL.md              ← REQUIRED, mit YAML-frontmatter
├── references/           ← Optional, Detail-Docs
│   ├── topic1.md
│   └── topic2.md
└── scripts/              ← Optional, Helper-Tools
    ├── helper.sh
    └── helper.py
```

## Frontmatter (kritisch)

```yaml
---
name: skill-name
description: Eine prägnante Beschreibung mit allen Trigger-Keywords. Was macht der Skill, wann soll er getriggert werden, was sind alternative Begriffe / Synonyme. Auf Deutsch oder Englisch — passend zum Bot-Use-Case.
---
```

### Regel #1 — Folder-Name MUSS matchen

**`<skill-name>/` Verzeichnis-Name MUSS exakt dem `name:` im frontmatter entsprechen.**

```bash
# RICHTIG:
skills/broli-search/SKILL.md          # name: broli-search

# FALSCH (skill wird NICHT geladen):
skills/broli-search-skill/SKILL.md    # name: broli-search
```

Beim Mismatch: openclaw silently ignoriert den skill, kein Fehler. Diagnose: `openclaw skills list` zeigt ihn nicht.

### Regel #2 — `description` ist entscheidend für Trigger

LLM entscheidet anhand der `description` ob der Skill geladen wird. Best practice:

- **Trigger-Keywords prominent**: alle deutschen + englischen Begriffe inkl. Slang
  - Beispiel TTS: "Sprache, Sprachausgabe, voice, audio, sprich, sag, vorlesen"
- **Verben am Anfang** (Imperativ-style): "Steuere..., Erzeuge..., Verwalte..."
- **Use-cases auflisten**: "Verwende diesen Skill wenn der User X, Y oder Z möchte"
- **Negative trigger** (was NICHT triggern soll): "Triggere NICHT wenn..."

### Regel #3 — KEINE Sonderzeichen die YAML-Parser stören

**Don't:**
- Em-dashes `—` (manche Parser interpretieren als Listen-Marker)
- `[[double brackets]]` im description-Text (LLM-Templating-Tag, könnte aktiviert werden)
- Zeilenumbrüche im description-String ohne YAML-`>`-blocks

**Do:**
- Plain hyphens `-`
- Description komplett auf einer Zeile (oder mit `description: >` block)

## SKILL.md Body — Structure

Empfohlenes Layout:

```markdown
# <Skill Name>

## Workflow / Quick Start
(Wie nutze ich diesen Skill — der wichtigste Teil!)

## References Index
| Aufgabe | Datei |
|---------|-------|
| Topic 1 | references/topic1.md |
| Topic 2 | references/topic2.md |

## Helper Scripts
| Script | Zweck |
|--------|-------|
| scripts/x.sh | ... |

## Examples
(2-3 konkrete Copy-Paste-fertige Beispiele)

## Troubleshooting
(Häufige Fehler + Fix)
```

## File Permissions auf Red/Hermes

Skills im Container-Volume `/root/.openclaw/skills/`:
- Owner: `root:root`
- mode: 644 für md, 755 für scripts
- Edit-Reihenfolge: SKILL.md anlegen, dann skill-loader picks it up beim restart

```bash
sudo chown -R root:root <skill-dir>
sudo chmod 644 <skill-dir>/SKILL.md <skill-dir>/references/*.md
sudo chmod 755 <skill-dir>/scripts/*
```

## Verification

Nach Install:
```bash
docker restart red             # oder hermes_anton
docker exec red sh -c "openclaw skills list 2>/dev/null" | grep <skill-name>
docker exec red sh -c "openclaw skills info <skill-name> 2>&1" | head
```

Erwartetes Ergebnis: `✓ ready` Status mit der korrekten Description.

## Wenn skill nicht erkannt wird (debug-flow)

1. **Folder-name check**: matcht es `name:` im frontmatter?
2. **YAML valid?**: `head -5 SKILL.md | grep -E '^name:|^description:'` — beide vorhanden?
3. **Special chars?**: `head -5 SKILL.md | cat -A` — em-dashes oder hidden chars?
4. **Permissions?**: `ls -la SKILL.md` — readable?
5. **Backup-Files?**: `ls <skills-dir>/<skill-name>.old.*` — alte Backups mit gleichem name in frontmatter? → löschen
6. **Container restart?**: `docker restart <container>` und 6-8s warten
