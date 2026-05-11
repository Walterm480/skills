---
name: file-explorer
description: Schnelles Anzeigen von Dateien und Ordnern im Dateisystem. Verwenden wenn der Benutzer Dateien oder Ordner anzeigen, auflisten oder durchsuchen möchte — z.B. "zeige mir alle Dateien in /root", "was ist im .openclaw Ordner", "liste alle Ordner auf", "zeig mir die Verzeichnisstruktur". Auch für tiefere Verschachtelungen und gezielte Pfad-Suchen.
---

# File Explorer

Schnelles Datei- und Ordner-Listing über `scripts/explore.sh` oder direkte `find`/`ls` Befehle.

## Schnell-Befehle

### Oberste Ebene eines Verzeichnisses (Tiefe 1)
```bash
bash scripts/explore.sh /root 1
```

### Tieferes Listing (Tiefe 2–4)
```bash
bash scripts/explore.sh /root/.openclaw 2
```

### Nur Ordner anzeigen
```bash
find /root/.openclaw -maxdepth 2 -type d | sort
```

### Nur Dateien anzeigen
```bash
find /root/.openclaw -maxdepth 3 -type f | sort
```

### Mit Details (Berechtigungen, Grösse, Datum)
```bash
ls -la /root/.openclaw/
```

### Alle Dateien rekursiv (keine Tiefenbegrenzung)
```bash
find /pfad -type f | sort
```

## Wichtige Pfade im System

| Pfad | Inhalt |
|------|--------|
| `/root/` | Root-Home (`.openclaw`, `.bun`, `.npm`) |
| `/root/.openclaw/` | OpenClaw-Kern (agents, skills, workspace, cron, logs, ...) |
| `/root/.openclaw/workspace/` | Arbeitsbereich (AGENTS.md, SOUL.md, news/, security/, ...) |
| `/root/.openclaw/skills/` | Installierte Skills |
| `/root/.openclaw/workspace/news/` | News-Dateien für Morgen-Briefing |
| `/root/.openclaw/workspace/security/` | Security-Dateien für Morgen-Briefing |

## Hinweise

- `maxdepth 1` = nur direkter Inhalt, kein Unterordner
- `maxdepth 3` = für vollständige Übersicht empfohlen
- Für alle Dateien ohne Limit: `find /pfad -type f | sort`
- Versteckte Dateien (`.xxx`) werden von `find` immer angezeigt, von `ls` nur mit `-a`
