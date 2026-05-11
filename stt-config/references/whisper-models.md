# Whisper Modelle und Performance

## Aktuell laufendes Modell
- **Engine**: faster_whisper 1.2.1
- **Docker Image**: `onerahmet/openai-whisper-asr-webservice:latest` (= v1.9.1, Stand April 2026)
- **Modell**: base (74M Parameter)
- **Hardware**: CPU (ROG, kein GPU-Offload)
- **Latenz**: ~1-3s für kurze Sprachnachrichten

## Verfügbare Modelle (aufsteigend nach Qualität)
| Modell | Grösse | WER | CPU-Latenz | Hinweis |
|---|---|---|---|---|
| tiny | 39M | hoch | ~0.5s | |
| **base** ✅ | 74M | mittel | ~1-2s | Aktuell aktiv |
| small | 244M | gut | ~4-6s | |
| medium | 769M | sehr gut | ~15s | |
| large-v3 | 1550M | exzellent | ~60s+ | |
| **large-v3-turbo** | 809M | exzellent | ~20-30s | ⭐ Neu! 2-3x schneller als large-v3, fast gleiche Qualität |

### Empfehlung für CPU
- **Schnell/Echtzeit**: `base` (aktuell)
- **Beste Qualität/CPU**: `large-v3-turbo` — guter Kompromiss zwischen Speed und Genauigkeit

## Modell wechseln

In `/home/walter/sprachinterface/docker-compose.yml`:
```yaml
services:
  whisper:
    environment:
      - ASR_MODEL=small   # tiny, base, small, medium, large-v3, large-v3-turbo
```
Dann: `docker compose restart whisper`

## Neue Features (faster-whisper ≥ 1.1.0)
- **Batched Inference**: 4x schneller bei langen Audios — `batch_size` Parameter
- **VAD-Filter**: 3x schneller auf CPU
- **Feature Extraction**: 3x schneller
- **Multilingual**: Option `multilingual=true` für codeswitching (mittlere Modelle)
- **large-v3-turbo**: Neues kompaktes Hochqualitäts-Modell

## Docker Image Versionen (onerahmet/openai-whisper-asr-webservice)
| Tag | Version | Beschreibung |
|---|---|---|
| `latest` | v1.9.1 | CPU (amd64 + arm64), ~2.3 GB |
| `latest-gpu` | v1.9.1-gpu | GPU (CUDA), ~10 GB |
| `v1.9.1` | v1.9.1 | Stabil CPU |
| `v1.9.1-gpu` | v1.9.1-gpu | Stabil GPU |

## Sprachen
Whisper erkennt automatisch die Sprache (`language` weglassen) oder fixiert sie:
- `language=de` — Deutsch
- `language=en` — Englisch  
- `language=ru` — Russisch
- Auto-Detection empfohlen für multilingualen Einsatz
