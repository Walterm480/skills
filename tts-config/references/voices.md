# Stimmen pro Bot und Sprache

## Aktuelle Konfiguration

| Bot | Provider | Stimme | Sprache |
|---|---|---|---|
| Anton | XTTS v2 (Port 8084) | Conrad | Deutsch |
| Blue | — | — | — |
| Red | — | — | — |

## Empfohlene Stimmen

### Deutsch
- `Conrad.wav` — Microsoft Conrad Neural (männlich, professionell)
- Alternativ: Microsoft `de-DE-KatjaNeural` (weiblich)

### Russisch
- Neue Referenz via `ru-RU-DmitryNeural` (männlich) generieren

### Englisch
- Neue Referenz via `en-US-GuyNeural` oder `en-US-JennyNeural` generieren

### Französisch
- Neue Referenz via `fr-FR-HenriNeural` generieren

## Neues Referenzaudio erstellen

Mindestlänge: 10+ Sekunden natürliche Sprache (kein Sinus/Ton).

```bash
# Edge-TTS im Chatterbox-Container nutzen
docker exec chatterbox python3 -c "
import asyncio, edge_tts
async def run():
    text = 'Längerer natürlicher Text für besseres Voice Cloning...'
    tts = edge_tts.Communicate(text=text, voice='VOICE_ID')
    await tts.save('/tmp/new_voice.mp3')
asyncio.run(run())
"
# Zu WAV konvertieren (24kHz mono = XTTS-Format)
docker exec chatterbox ffmpeg -y -i /tmp/new_voice.mp3 -ar 24000 -ac 1 \
  /app/voices/NewVoice.wav
# Prüfen
docker exec chatterbox ls -lh /app/voices/
```
