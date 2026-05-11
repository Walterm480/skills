# Chatterbox TTS — API-Referenz

**Base URL**: `http://192.168.80.112:8082`  
**Docs**: `http://192.168.80.112:8082/docs` (Swagger UI)

---

## POST /tts — Text zu Sprache

Synthesiert Audio aus Text. Gibt WAV-Audio zurück.

### Request

```http
POST /tts
Content-Type: application/json
```

### Body-Parameter

| Parameter | Typ | Pflicht | Beschreibung |
|-----------|-----|---------|--------------|
| `text` | string | ✅ | Zu sprechender Text |
| `voice_mode` | string | ✅ | `"predefined"` oder `"upload"` |
| `predefined_voice_id` | string | bei `predefined` | Dateiname der Voice (z.B. `"Conrad.wav"`) |
| `language` | string | ❌ | Sprach-Code (z.B. `"de"`, `"en"`) — nur Multilingual |
| `exaggeration` | float | ❌ | Emotionale Intensität: 0.0–1.0 (Standard: 0.5) |
| `cfg_weight` | float | ❌ | CFG-Stärke: 0.0–1.0 (Standard: 0.5) — nur `chatterbox` Modell |

### Beispiel — Deutsch mit Conrad-Stimme

```bash
curl -X POST http://192.168.80.112:8082/tts \
  -H "Content-Type: application/json" \
  -d '{
    "text": "Guten Morgen! Der Server ist bereit.",
    "voice_mode": "predefined",
    "predefined_voice_id": "Conrad.wav",
    "language": "de",
    "exaggeration": 0.5,
    "cfg_weight": 0.5
  }' \
  --output output.wav
```

### Beispiel — Englisch mit Paralinguistic Tags (nur Turbo-Modell)

```bash
curl -X POST http://192.168.80.112:8082/tts \
  -H "Content-Type: application/json" \
  -d '{
    "text": "That is hilarious [laugh] I cannot believe it [chuckle]",
    "voice_mode": "predefined",
    "predefined_voice_id": "Conrad.wav",
    "language": "en",
    "exaggeration": 0.7
  }' \
  --output output.wav
```

### Antwort

- **Content-Type**: `audio/wav`
- **Body**: WAV-Audiodaten (binary)

---

## GET /voices — Voices auflisten

```bash
curl http://192.168.80.112:8082/voices
```

### Antwort (JSON)

```json
["Conrad.wav", "AnotherVoice.wav"]
```

---

## GET /health — Server-Status

```bash
curl http://192.168.80.112:8082/health
```

### Antwort

```json
{"status": "ok"}
```

---

## Paralinguistic Tags (nur Turbo-Modell)

Folgende Tags können im Text eingebettet werden:

| Tag | Effekt |
|-----|--------|
| `[laugh]` | Lachen |
| `[chuckle]` | Kichern |
| `[cough]` | Husten |
| `[gasp]` | Keuchen/Aufschrecken |
| `[sigh]` | Seufzen |
| `[clears throat]` | Räuspern |

**Wichtig**: Nur mit Modell `chatterbox-turbo` funktionsfähig!

---

## Voice Upload (voice_mode: upload)

Eigene WAV-Datei als Voice-Referenz hochladen:

```bash
curl -X POST http://192.168.80.112:8082/tts \
  -F "text=Hallo Welt" \
  -F "voice_mode=upload" \
  -F "voice_file=@/local/path/to/voice.wav" \
  -F "language=de" \
  --output output.wav
```

> **Tipp**: WAV muss 24kHz mono sein. Mit ffmpeg konvertieren:
> ```bash
> ffmpeg -i input.mp3 -ar 24000 -ac 1 output.wav
> ```

---

## Python-Beispiel

```python
import requests

def chatterbox_tts(text: str, voice: str = "Conrad.wav", lang: str = "de") -> bytes:
    resp = requests.post(
        "http://192.168.80.112:8082/tts",
        json={
            "text": text,
            "voice_mode": "predefined",
            "predefined_voice_id": voice,
            "language": lang,
            "exaggeration": 0.5,
            "cfg_weight": 0.5,
        },
        timeout=60,
    )
    resp.raise_for_status()
    return resp.content  # WAV-Bytes

# Verwendung
audio = chatterbox_tts("Hallo Walter!")
with open("output.wav", "wb") as f:
    f.write(audio)
```
