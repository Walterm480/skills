# XTTS v2 API Referenz

## Nativer Endpoint (Port 8083)

### TTS generieren
```
POST /tts_to_audio/
Content-Type: application/json

{
  "text": "Hallo Welt",
  "speaker_wav": "Conrad",     // ohne .wav
  "language": "de"              // de, en, ru, fr, es, ...
}
→ audio/wav
```

### Speakers auflisten
```
GET /speakers
→ [{"name":"Conrad","voice_id":"Conrad","preview_url":"..."}]
```

### Speaker-Ordner setzen (nach Neustart nötig)
```
POST /set_speaker_folder
{"speaker_folder": "/home/user/xtts-api-server/speakers"}
```

### Unterstützte Sprachen
`ar, da, de, el, en, es, fi, fr, he, hi, it, ja, ko, ms, nl, no, pl, pt, ru, sv, sw, tr, zh`

## OpenAI-Proxy Endpoint (Port 8084)

```
POST /v1/audio/speech
Content-Type: application/json

{
  "input": "Hallo Welt",
  "voice": "Conrad",
  "language": "de",      // default: "de"
  "model": "tts-1"       // ignoriert, nur für Kompatibilität
}
→ audio/wav
```

Proxy-Quellcode: `/home/walter/xtts/proxy.py`

## Docker-Compose
Pfad: `/home/walter/xtts/docker-compose.yml`

```yaml
services:
  xtts:
    image: daswer123/xtts-api-server:latest
    container_name: xtts
    ports:
      - '8083:8020'
      - '8084:8084'
    volumes:
      - /home/walter/xtts/voices:/home/user/xtts-api-server/speakers
      - /home/walter/xtts/models:/home/user/xtts-api-server/models
      - /home/walter/xtts/proxy.py:/tmp/proxy.py
```
