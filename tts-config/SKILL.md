---
name: tts-config
description: Konfiguriere und debugge Text-to-Speech (TTS) für OpenClaw-Bots (Anton, Blue, Red). Verwende diesen Skill wenn du TTS einrichten, die Stimme ändern, einen TTS-Provider wechseln, Sprachqualitätsprobleme beheben oder einen neuen Bot mit Sprachausgabe ausstatten willst. Auch für XTTS v2, Chatterbox, Microsoft Edge TTS, den XTTS-Proxy und das Referenzaudio (Conrad.wav) zuständig.
---

# TTS-Konfiguration

## Infrastruktur (ROG 192.168.80.112)

| Service | Port | Endpoint |
|---|---|---|
| XTTS v2 API (nativ) | 8083 | `POST /tts_to_audio/` |
| XTTS OpenAI-Proxy | 8084 | `POST /v1/audio/speech` |
| Chatterbox | 8082 | `POST /v1/audio/speech` (OpenAI-kompatibel, English only!) |

**Wichtig:** Chatterbox-Turbo ist English-only. Für Deutsch/Russisch/Französisch → XTTS v2 oder Chatterbox-Multilingual.

## OpenClaw TTS-Provider

OpenClaw unterstützt nur: `openai`, `microsoft`, `elevenlabs`. Kein `cli`-Provider.

### XTTS v2 (empfohlen, lokal, multilingual)
```json
"messages": {
  "tts": {
    "auto": "inbound",
    "provider": "openai",
    "openai": {
      "baseUrl": "http://192.168.80.112:8084/v1",
      "apiKey": "none",
      "model": "tts-1",
      "voice": "Conrad"
    }
  }
}
```
Port **8084** = OpenAI-Proxy → übersetzt auf nativen XTTS-Endpoint mit `language: "de"`.

### Microsoft Edge TTS (Cloud, kein API-Key, Fallback)
```json
"messages": {
  "tts": {
    "auto": "inbound",
    "provider": "microsoft",
    "microsoft": {
      "enabled": true,
      "voice": "de-DE-ConradNeural",
      "lang": "de-DE",
      "outputFormat": "audio-24khz-48kbitrate-mono-mp3"
    }
  }
}
```

## XTTS Voices

Voices liegen in `/home/walter/xtts/voices/` (gemountet nach `/home/user/xtts-api-server/speakers/`).

| File | Beschreibung |
|---|---|
| `Conrad.wav` | 19s, 24kHz mono, generiert via Microsoft Edge TTS `de-DE-ConradNeural` |
| `Emily.wav` | 6s Sinus (synthetisch, schlechte Qualität, nicht nutzen) |

**Nach Container-Neustart** Speaker-Folder neu setzen:
```bash
curl -X POST http://192.168.80.112:8083/set_speaker_folder \
  -H 'Content-Type: application/json' \
  -d '{"speaker_folder":"/home/user/xtts-api-server/speakers"}'
```

## Proxy (Port 8084)

Läuft als Python-Prozess im XTTS-Container. Nach Container-Neustart manuell starten:
```bash
sshpass -p 'walterrog' ssh walter@192.168.80.112 \
  "docker exec -d xtts python3 /app/proxy.py"
```

Proxy-Code: `/home/walter/xtts/proxy.py` (gemountet als `/tmp/proxy.py` → `/app/proxy.py`)

## Neues Referenzaudio generieren

```bash
# Im Chatterbox-Container (hat edge-tts installiert)
docker exec chatterbox python3 -c "
import asyncio, edge_tts
async def run():
    tts = edge_tts.Communicate(text='...text...', voice='de-DE-ConradNeural')
    await tts.save('/tmp/ref.mp3')
asyncio.run(run())
"
# MP3 → WAV (24kHz mono für XTTS)
docker exec chatterbox ffmpeg -y -i /tmp/ref.mp3 -ar 24000 -ac 1 /app/voices/NEUESTIMME.wav
```

## Bot openclaw.json Pfade

| Bot | Config-Pfad |
|---|---|
| Anton | `/home/walter/anton/dotopenclaw/openclaw.json` |
| Blue | `/home/walter/blue/dotopenclaw/openclaw.json` |
| Red (main) | `/root/.openclaw/openclaw.json` |

## Bekannte Probleme

- **"Klingt wie Ausländer"**: Chatterbox-Turbo ist English-only → auf XTTS Port 8084 wechseln
- **Speaker nicht gefunden**: Nach Neustart `set_speaker_folder` aufrufen
- **Proxy tot nach Neustart**: `docker exec -d xtts python3 /app/proxy.py` ausführen
- **OpenAI 404**: XTTS-Image hat kein `/v1/audio/speech` → Port 8084 (Proxy) nutzen, nicht 8083

## Details

Siehe `references/xtts-api.md` für vollständige XTTS API-Referenz.
Siehe `references/voices.md` für Sprachauswahl pro Bot und Sprache.
