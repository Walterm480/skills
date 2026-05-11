---
name: stt-config
description: Konfiguriere und debugge Speech-to-Text (STT) für OpenClaw-Bots (Anton, Blue, Red). Verwende diesen Skill wenn du STT einrichten, Whisper konfigurieren, Audio-Transkription testen, STT-Fehler debuggen oder einen Bot mit Spracheingabe ausstatten willst. Auch für die tools.media.audio Konfiguration in openclaw.json zuständig.
---

# STT-Konfiguration

## Infrastruktur (ROG 192.168.80.112)

| Service | Port | Beschreibung |
|---|---|---|
| Whisper ASR | 8081 | `onerahmet/openai-whisper-asr-webservice:latest` (v1.9.1), faster_whisper 1.2.1, base-Modell, CPU |

## OpenClaw STT-Konfiguration

STT wird in `tools.media.audio` konfiguriert (nicht in `messages`).

### Whisper STT (aktuell bei Anton)
```json
"tools": {
  "media": {
    "audio": {
      "enabled": true,
      "maxBytes": 20971520,
      "scope": {
        "default": "deny",
        "rules": [{"action": "allow", "match": {"chatType": "direct"}}]
      },
      "models": [
        {
          "type": "cli",
          "capabilities": ["audio"],
          "command": "curl",
          "args": [
            "-s", "-X", "POST",
            "http://192.168.80.112:8081/asr?encode=true&task=transcribe&output=txt",
            "-F", "audio_file=@{{MediaPath}}"
          ]
        }
      ]
    }
  }
}
```

**Wichtige Details:**
- `capabilities: ["audio"]` ist **zwingend** — ohne es wird STT nicht aktiviert
- Query-Parameter müssen **in der URL** stehen, nicht via `-G` Flag
- `{{MediaPath}}` wird von OpenClaw mit dem temporären Audio-Dateipfad ersetzt
- `output=txt` gibt reinen Text zurück (kein JSON)

## Whisper API Endpunkte

```
POST /asr?encode=true&task=transcribe&output=txt
  -F audio_file=@<datei>
→ "Transkribierter Text"

POST /asr?encode=true&task=transcribe&language=de&output=json
→ {"text": "...", "segments": [...]}

GET /v1/models
→ Verfügbare Modelle auflisten

GET /docs
→ OpenAPI Swagger UI (alle Endpunkte)
```

**Parameter:**
- `encode=true` — Audio vor Verarbeitung normalisieren (empfohlen)
- `task=transcribe` — Transkription (alternativ: `translate` für Übersetzung zu Englisch)
- `language=de` — Sprache fixieren (auto-detect wenn weggelassen)
- `output=txt|json|vtt|srt|tsv`
- `word_timestamps=true` — Wort-genaue Zeitstempel (neu in v1.1+)
- `multilingual=true` — Codeswitching ermöglichen (neu in v1.1+, für medium/small)

## Testen

```bash
# Direkt testen
curl -X POST 'http://192.168.80.112:8081/asr?encode=true&task=transcribe&output=txt' \
  -F 'audio_file=@/pfad/zur/audio.ogg'

# Verfügbare Modelle prüfen
curl http://192.168.80.112:8081/v1/models
```

## Bot openclaw.json Pfade

| Bot | Config-Pfad |
|---|---|
| Anton | `/home/walter/anton/dotopenclaw/openclaw.json` |
| Blue | `/home/walter/blue/dotopenclaw/openclaw.json` |
| Red (main) | `/root/.openclaw/openclaw.json` |

## Bekannte Probleme & Fixes

| Problem | Ursache | Fix |
|---|---|---|
| STT wird nicht ausgelöst | `capabilities: ["audio"]` fehlt | In `models[0]` hinzufügen |
| curl gibt Fehler zurück | `-G` Flag zusammen mit `-F` | `-G` entfernen, Params in URL |
| `openclaw.json` ist Symlink | Symlink auf `/proc/self/fd/0` | Direkt auf Host schreiben: `/home/walter/BOT/dotopenclaw/openclaw.json` |
| Leere Transkription | Audio zu kurz oder falsches Format | `encode=true` setzen, min. 0.5s Audio |

## Sprachinterface docker-compose

Pfad auf ROG: `/home/walter/sprachinterface/docker-compose.yml`

Whisper-Container neustarten:
```bash
cd /home/walter/sprachinterface && docker compose restart whisper
```
