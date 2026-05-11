---
name: chatterbox
description: Verwalte Chatterbox TTS auf ROG (192.168.80.112:8082). Verwende diesen Skill wenn du Chatterbox testen, Voices erstellen/auflisten, Modelle wechseln, den Server starten/stoppen oder Fehler debuggen willst. Auch für Sprach-Syntheseaufgaben direkt via API.
---

# Chatterbox TTS Skill

## Infrastruktur

| Was | Wo |
|-----|----|
| Host | ROG — 192.168.80.112 |
| Port | 8082 |
| SSH | `ssh walter@192.168.80.112` (Pass: walterrog) |
| docker-compose | `/home/walter/sprachinterface/docker-compose.yml` |
| Config | `/home/walter/sprachinterface/chatterbox-src/config.yaml` |
| Voices | `/home/walter/sprachinterface/models/chatterbox/voices/` |
| HF Cache | Docker Volume `chatterbox_hf_cache` (persistent) |

## Aktueller Stand

- **Modell**: `chatterbox-multilingual` (500M, 23 Sprachen)
- **Sprache**: `de`
- **Stimme**: `Conrad.wav` (19s, 24kHz mono, Edge TTS de-DE-ConradNeural)
- **Device**: `cpu`

## Schnell-Test

```bash
curl -s -X POST http://192.168.80.112:8082/tts \
  -H "Content-Type: application/json" \
  -d '{"text":"Hallo Welt","voice_mode":"predefined","predefined_voice_id":"Conrad.wav","language":"de","exaggeration":0.5,"cfg_weight":0.5}' \
  --output /tmp/test.wav && aplay /tmp/test.wav
```

## Server-Verwaltung (via SSH auf ROG)

```bash
# Status
ssh walter@192.168.80.112 "cd /home/walter/sprachinterface && docker compose ps chatterbox"

# Neu starten
ssh walter@192.168.80.112 "cd /home/walter/sprachinterface && docker compose restart chatterbox"

# Logs
ssh walter@192.168.80.112 "docker logs chatterbox --tail 50"

# Health-Check
curl -s http://192.168.80.112:8082/health
```

## Modell wechseln

1. Config auf Host bearbeiten (NICHT im Container — Device busy):
```bash
sshpass -p 'walterrog' ssh -o StrictHostKeyChecking=no walter@192.168.80.112 \
  "sed -i 's/repo_id: .*/repo_id: chatterbox-turbo/' /home/walter/sprachinterface/chatterbox-src/config.yaml"
```

2. Container neu starten:
```bash
ssh walter@192.168.80.112 "cd /home/walter/sprachinterface && docker compose restart chatterbox"
```

## Neue Voice erstellen

```bash
# Schritt 1: Audio generieren (edge-tts ist im Container verfügbar)
ssh walter@192.168.80.112 "docker exec chatterbox python3 -c \"
import asyncio, edge_tts
async def run():
    tts = edge_tts.Communicate(text='Längerer natürlicher Text mindestens zehn Sekunden lang für gutes Voice Cloning Ergebnis.', voice='de-DE-ConradNeural')
    await tts.save('/tmp/new.mp3')
asyncio.run(run())
\""

# Schritt 2: Konvertieren zu 24kHz mono WAV
ssh walter@192.168.80.112 "docker exec chatterbox ffmpeg -y -i /tmp/new.mp3 -ar 24000 -ac 1 /app/voices/NeueStiimme.wav"

# Voices-Liste prüfen
curl -s http://192.168.80.112:8082/voices
```

## Bekannte Probleme & Fixes

### CUDA-Fehler auf CPU (Multilingual)
**Problem**: `torch.load` schlägt fehl ohne `map_location='cpu'`  
**Fix**: Datei `/usr/local/lib/python3.10/dist-packages/chatterbox/mtl_tts.py` im Container patchen

```bash
ssh walter@192.168.80.112 "docker exec chatterbox sed -i \
  's/torch.load(/torch.load(map_location=\"cpu\", /g' \
  /usr/local/lib/python3.10/dist-packages/chatterbox/mtl_tts.py"
ssh walter@192.168.80.112 "docker compose -f /home/walter/sprachinterface/docker-compose.yml restart chatterbox"
```

### Config kann nicht per sed im Container bearbeitet werden
**Problem**: `/app/config.yaml` ist ein Bind-Mount → `Device busy`  
**Fix**: Immer auf dem **Host** bearbeiten: `/home/walter/sprachinterface/chatterbox-src/config.yaml`

## OpenClaw Integration

Chatterbox hat **keinen** `/v1/audio/speech` Endpoint (nicht OpenAI-kompatibel).  
→ Anton nutzt XTTS (Port 8084) für TTS.  
→ Chatterbox direkt nur via `curl` oder Script nutzbar.

Für eine vollständige API-Referenz: `references/api.md`  
Für Modellvergleich und Wechsel: `references/models.md`
